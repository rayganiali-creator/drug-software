"""Messaging restrictions, scoped clinical permissions and minimal audit events."""

import json


SCHEMA = """
CREATE TABLE IF NOT EXISTS chart_reviews(
 patient TEXT NOT NULL REFERENCES users, peer TEXT NOT NULL REFERENCES users,
 status TEXT NOT NULL, fields TEXT NOT NULL DEFAULT '[]', age INTEGER, sex TEXT,
 updated INTEGER NOT NULL, PRIMARY KEY(patient,peer));
CREATE TRIGGER IF NOT EXISTS revoke_chart_on_purge AFTER DELETE ON profiles BEGIN
 UPDATE chart_reviews SET status='revoked',fields='[]',age=NULL,sex=NULL WHERE patient=OLD.uid AND status='granted';
END;
CREATE TABLE IF NOT EXISTS contact_blocks(
    actor TEXT NOT NULL REFERENCES users, peer TEXT NOT NULL REFERENCES users,
    PRIMARY KEY(actor,peer));
CREATE TABLE IF NOT EXISTS chat_versions(
    uid TEXT PRIMARY KEY REFERENCES users, revision INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS chat_receipts(
    message_id INTEGER PRIMARY KEY REFERENCES messages(id) ON DELETE CASCADE,
    delivered INTEGER, seen INTEGER);
CREATE TABLE IF NOT EXISTS industry_purpose(
 patient TEXT REFERENCES users, peer TEXT REFERENCES users, purpose TEXT NOT NULL,
 PRIMARY KEY(patient,peer));
CREATE TABLE IF NOT EXISTS clinical_permissions(
    patient TEXT NOT NULL REFERENCES users, peer TEXT NOT NULL REFERENCES users,
    scope TEXT NOT NULL CHECK(scope IN ('medications','clinical')),
    status TEXT NOT NULL CHECK(status IN ('pending','granted','denied','revoked')),
    updated INTEGER NOT NULL, PRIMARY KEY(patient,peer,scope));
CREATE TABLE IF NOT EXISTS audit_events(
    id INTEGER PRIMARY KEY, actor TEXT NOT NULL REFERENCES users,
    subject TEXT REFERENCES users, action TEXT NOT NULL, scope TEXT NOT NULL,
    created INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS audit_subject ON audit_events(subject,id);
"""

ROUTES = {"review_suspend","review_again","review_reply","reviews","block", "blocks", "receipts", "inbox", "medical_request",
          "medical_permissions", "medical_respond", "medical_revoke", "audit"}


def bump_chat(db, *users):
    db.executemany(
        "INSERT INTO chat_versions VALUES(?,1) ON CONFLICT(uid) DO UPDATE SET revision=revision+1",
        [(uid,) for uid in set(users)],
    )


def chat_version(db, uid):
    row = db.execute("SELECT revision FROM chat_versions WHERE uid=?", (uid,)).fetchone()
    return row[0] if row else 0


def audit(db, actor, subject, action, scope, timestamp):
    db.execute(
        "INSERT INTO audit_events(actor,subject,action,scope,created) VALUES(?,?,?,?,?)",
        (actor, subject, action, scope, timestamp),
    )


def blocked(db, a, b):
    return db.execute(
        "SELECT 1 FROM contact_blocks WHERE (actor=? AND peer=?) OR (actor=? AND peer=?)",
        (a, b, b, a),
    ).fetchone() is not None


def expire(db,ts):
    for p,u in db.execute("SELECT patient,peer FROM chart_reviews WHERE status='granted' AND expires>0 AND expires<=?",(ts,)).fetchall():
        db.execute("UPDATE chart_reviews SET status='expired',fields='[]',age=NULL,sex=NULL,updated=? WHERE patient=? AND peer=?",(ts,p,u))
        db.execute("UPDATE clinical_permissions SET status='revoked',updated=? WHERE patient=? AND peer=?",(ts,p,u))
        audit(db,p,p,'review.expired',u,ts)
        bump_chat(db,p,u)


def scopes(db, patient, peer):
    if blocked(db, patient, peer):
        return set()
    explicit = {
        row["scope"]: row["status"]
        for row in db.execute(
            "SELECT scope,status FROM clinical_permissions WHERE patient=? AND peer=?",
            (patient, peer),
        )
    }
    role = db.execute("SELECT role FROM users WHERE id=? AND enabled", (peer,)).fetchone()
    if not role or role["role"] not in ("physician", "pharmacist", "industry"):
        return set()
    if role["role"] == "industry" and not db.execute(
        "SELECT 1 FROM industry_purpose WHERE patient=? AND peer=? AND purpose='medication_review'",
        (patient, peer),
    ).fetchone():
        return set()
    review = db.execute("SELECT fields FROM chart_reviews WHERE patient=? AND peer=? AND status='granted'", (patient,peer)).fetchone()
    shared = set(json.loads(review["fields"])) if review else set()
    eligible = ("medications",) if role["role"] == "industry" else ("medications", "clinical")
    if role["role"]=="industry": shared &= {"medications"}
    return shared | {
        scope for scope in eligible
        if explicit.get(scope) == "granted"
    }


def handle(db, me, route, data, api):
    uid, role = me["id"], me["role"]
    timestamp = api.now()
    if route in ("review_suspend","review_again"):
        peer=api.clean(data.get("peer"),32)
        other=db.execute("SELECT * FROM users WHERE id=?",(peer,)).fetchone()
        if not other or not api.can_message(db,me,other):
            raise api.Error(403)
        if route=="review_suspend":
            if role!="patient" or other["role"] not in api.PUBLIC_ROLES:
                raise api.Error(403)
            patient,provider=uid,peer
            result=db.execute("UPDATE chart_reviews SET status='suspended',fields='[]',age=NULL,sex=NULL,expires=0,updated=? WHERE patient=? AND peer=? AND status='granted'",(timestamp,uid,peer))
            db.execute("UPDATE clinical_permissions SET status='revoked',updated=? WHERE patient=? AND peer=?",(timestamp,uid,peer))
        else:
            if role not in api.PUBLIC_ROLES or other["role"]!="patient":
                raise api.Error(403)
            patient,provider=peer,uid
            result=db.execute("UPDATE chart_reviews SET status='pending',expires=0,updated=? WHERE patient=? AND peer=? AND status IN ('revoked','expired','denied','suspended')",(timestamp,peer,uid))
        if not result.rowcount:
            raise api.Error(409)
        audit(db,uid,patient,route,provider,timestamp)
        bump_chat(db,uid,peer)
        return {}
    if route == "reviews":
        if role not in ("patient", *api.PUBLIC_ROLES):
            raise api.Error(403)
        owner, target = ("patient","peer") if role=="patient" else ("peer","patient")
        rows = db.execute(f"""SELECT u.id AS peer,u.name,u.role,r.status,r.fields,r.updated,NULLIF(r.expires,0) expires
            FROM chart_reviews r JOIN users u ON u.id=r.{target}
            WHERE r.{owner}=? AND u.enabled ORDER BY r.updated DESC""",(uid,))
        return {"items":[dict(r,fields=json.loads(r["fields"])) for r in rows if not blocked(db,uid,r["peer"])]}
    if route == "review_reply":
        peer = api.clean(data.get("peer"),32)
        other = db.execute("SELECT * FROM users WHERE id=?", (peer,)).fetchone()
        if role!="patient" or not other or other["role"] not in api.PUBLIC_ROLES or not api.can_message(db,me,other):
            raise api.Error(403)
        fields = data.get("fields")
        if not isinstance(fields,list) or len(fields)>6 or any(x not in ("medications","clinical","history","status","age","sex") for x in fields):
            raise api.Error(400)
        age = data.get("age") if "age" in fields else None
        sex = data.get("sex") if "sex" in fields else None
        if "age" in fields and (type(age)!=int or not 1<=age<=125) or "sex" in fields and sex not in ("female","male","other"):
            raise api.Error(400)
        if fields and not db.execute("SELECT 1 FROM profiles WHERE uid=? AND data IS NOT NULL",(uid,)).fetchone():
            raise api.Error(409)
        revoke = data.get("revoke") is True
        if revoke and fields:
            raise api.Error(400)
        status = "revoked" if revoke else "granted" if fields else "denied"
        days=data.get("days",30)
        if type(days)!=int or not 1<=days<=365 or len(set(fields))!=len(fields):
            raise api.Error(400)
        if other["role"]=="industry" and set(fields)-{"medications"}:
            raise api.Error(403)
        previous=db.execute("SELECT status FROM chart_reviews WHERE patient=? AND peer=?",(uid,peer)).fetchone()
        if not previous or (revoke and previous[0] not in ("granted","suspended")):
            raise api.Error(403)
        if not revoke and previous[0]!="pending" and not (data.get("renew") is True and fields):
            raise api.Error(403)
        expires=timestamp+days*86400 if fields else 0
        db.execute("""UPDATE chart_reviews SET status=?,fields=?,age=?,sex=?,updated=?,expires=?
            WHERE patient=? AND peer=?""",(status,json.dumps(fields),age,sex,timestamp,expires,uid,peer))
        db.execute("UPDATE clinical_permissions SET status='revoked',updated=? WHERE patient=? AND peer=?",(timestamp,uid,peer))
        audit(db,uid,uid,"review."+status,peer+" "+",".join(fields)+" until "+str(expires),timestamp)
        bump_chat(db,uid,peer)
        return {"status":status}
    if route == "audit":
        if role != "patient":
            raise api.Error(403)
        return {"events": [dict(row) for row in db.execute(
            """SELECT a.action,a.scope,a.created,u.name AS actor FROM audit_events a
               JOIN users u ON a.actor=u.id WHERE a.subject=? ORDER BY a.id DESC LIMIT 100""",
            (uid,),
        )]}
    if route == "blocks":
        return {"people": [api.public(row) for row in db.execute(
            "SELECT u.* FROM users u JOIN contact_blocks b ON b.peer=u.id WHERE b.actor=?",
            (uid,),
        )]}
    if route == "inbox":
        peers = db.execute(
            """SELECT DISTINCT CASE WHEN sender=? THEN recipient ELSE sender END AS peer
               FROM messages WHERE sender=? OR recipient=?
               UNION SELECT CASE WHEN sender=? THEN recipient ELSE sender END FROM chat_requests
               WHERE (sender=? OR recipient=?) AND status='accepted'""", (uid, uid, uid, uid, uid, uid),
        )
        result = []
        for (peer,) in peers:
            other = db.execute("SELECT * FROM users WHERE id=?", (peer,)).fetchone()
            if api.can_message(db, me, other):
                result.append(api.public(other))
        return {"people": result}
    if route == "medical_permissions":
        if role not in ("patient", *api.PUBLIC_ROLES):
            raise api.Error(403)
        owner = "patient" if role == "patient" else "peer"
        other = "peer" if role == "patient" else "patient"
        grants = [
            dict(row) for row in db.execute(
                f"""SELECT p.scope,p.status,p.updated,u.id AS peer,u.name,u.role
                    FROM clinical_permissions p JOIN users u ON p.{other}=u.id
                    WHERE p.{owner}=? ORDER BY p.updated DESC""", (uid,)
            )
        ]
        for permission in grants:
            if "industry" in (permission["role"], role):
                permission["purpose"] = "medication_review"
        return {"permissions": grants}
    peer = api.clean(data.get("peer"), 32)
    other = db.execute("SELECT * FROM users WHERE id=?", (peer,)).fetchone()
    if not other or uid == peer:
        raise api.Error(404)
    if route == "block":
        value = data.get("blocked")
        if type(value) is not bool:
            raise api.Error(400)
        if value:
            db.execute("INSERT OR IGNORE INTO contact_blocks VALUES(?,?)", (uid, peer))
            db.execute(
                """UPDATE chat_requests SET status='rejected',responded=?
                   WHERE status='pending' AND ((sender=? AND recipient=?) OR (sender=? AND recipient=?))""",
                (timestamp, uid, peer, peer, uid),
            )
            pairs = (uid, peer, peer, uid)
            db.execute("UPDATE chart_reviews SET status='revoked',fields='[]',age=NULL,sex=NULL WHERE (patient=? AND peer=?) OR (patient=? AND peer=?)",pairs)
            db.execute(
                """UPDATE clinical_permissions SET status='revoked',updated=?
                   WHERE (patient=? AND peer=?) OR (patient=? AND peer=?)""",
                (timestamp, *pairs),
            )
            db.execute(
                "DELETE FROM shares WHERE (patient=? AND peer=?) OR (patient=? AND peer=?)",
                pairs,
            )
        else:
            db.execute("DELETE FROM contact_blocks WHERE actor=? AND peer=?", (uid, peer))
        bump_chat(db, uid, peer)
        audit(db, uid, peer, "block" if value else "unblock", "chat", timestamp)
        return {}
    if route == "receipts":
        if not api.can_message(db, me, other):
            raise api.Error(403)
        ids, seen = data.get("ids"), data.get("seen")
        if not isinstance(ids, list) or not 1 <= len(ids) <= 40 or type(seen) is not bool:
            raise api.Error(400)
        if any(type(mid) is not int or not 0 < mid < 2**63 for mid in ids):
            raise api.Error(400)
        changed = db.executemany(
            """INSERT INTO chat_receipts(message_id,delivered,seen)
               SELECT id,?,? FROM messages WHERE id=? AND sender=? AND recipient=?
               ON CONFLICT(message_id) DO UPDATE SET
                 delivered=COALESCE(chat_receipts.delivered,excluded.delivered),
                 seen=COALESCE(chat_receipts.seen,excluded.seen)
               WHERE chat_receipts.delivered IS NULL OR (chat_receipts.seen IS NULL AND excluded.seen IS NOT NULL)""",
            [(timestamp, timestamp if seen else None, mid, peer, uid) for mid in set(ids)],
        ).rowcount
        if changed:
            bump_chat(db, peer)
        return {}
    scope = data.get("scope")
    if scope not in ("medications", "clinical"):
        raise api.Error(400)
    if route == "medical_request":
        if (role not in api.PUBLIC_ROLES or other["role"] != "patient"
                or (role == "industry" and scope != "medications")
                or not api.can_message(db, me, other)):
            raise api.Error(403)
        if role == "industry":
            if data.get("purpose") != "medication_review":
                raise api.Error(400)
            db.execute("INSERT OR IGNORE INTO industry_purpose VALUES(?,?,?)",
                       (peer, uid, "medication_review"))
        if scope in scopes(db, peer, uid):
            return {"status": "granted"}
        patient, clinician, state = peer, uid, "pending"
    else:
        if role != "patient" or other["role"] not in api.PUBLIC_ROLES:
            raise api.Error(403)
        patient, clinician = uid, peer
        if route == "medical_respond":
            if type(data.get("accept")) is not bool:
                raise api.Error(400)
            if not api.can_message(db, me, other) or not db.execute(
                """SELECT 1 FROM clinical_permissions
                   WHERE patient=? AND peer=? AND scope=? AND status='pending'""",
                (uid, peer, scope),
            ).fetchone():
                raise api.Error(403)
            state = "granted" if data["accept"] else "denied"
        else:
            state = "revoked"
            review = db.execute("SELECT fields FROM chart_reviews WHERE patient=? AND peer=? AND status='granted'",(uid,peer)).fetchone()
            if review and scope in json.loads(review["fields"]):
                remaining = [f for f in json.loads(review["fields"]) if f!=scope]
                db.execute("UPDATE chart_reviews SET fields=?,status=?,updated=? WHERE patient=? AND peer=?",
                           (json.dumps(remaining),"granted" if remaining else "revoked",timestamp,uid,peer))
    db.execute(
        """INSERT INTO clinical_permissions VALUES(?,?,?,?,?)
           ON CONFLICT(patient,peer,scope) DO UPDATE SET status=excluded.status,updated=excluded.updated""",
        (patient, clinician, scope, state, timestamp),
    )
    audit(db, uid, patient, f"medical.{state}", scope, timestamp)
    return {"status": state}


def filtered_profile(profile, permissions):
    response = {k:profile[k] for k in ("history","status") if k in permissions and k in profile}
    if "medications" in permissions:
        allowed = {"generic","brand","strength","doseBegin","muted","doseForm", "doseAmount", "reminder", "doseMode", "doseInterval",
                   "doseStart", "doseDays", "doseEnd", "doseAlerts", "frequency"}
        response["medications"] = [
            {"drug": medication["drug"], "details": json.dumps(
                {key: value for key, value in json.loads(medication["details"]).items()
                 if key in allowed}, ensure_ascii=False, separators=(",", ":")
            )}
            for medication in profile["medications"]
        ]
    if "clinical" in permissions and "clinical" in profile:
        response["clinical"] = profile["clinical"]
    return response
