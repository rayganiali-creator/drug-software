"""Non-generative intent signals, topic carryover and evidence diagnostics."""
import re
import interactions,knowledge,online14,cv_evidence as cv

def classify(q):
    if re.search('ارسال کن|پیام بده|یادآور.*(بذار|تنظیم کن)|نسخه.*تغییر بده',q):return 'action'
    if online14.requested(q):return 'research'
    if re.search('مقایسه|تفاوت|فرق|compare|versus',q,re.I):return 'compare'
    if knowledge.is_followup(q):return 'followup'
    if re.search('چیکار|چه کار|راهکار|چگونه|چطور|how to',q,re.I):return 'steps'
    return 'explain'

def clarify(q,prior):
    if classify(q)=='action':
        return dict(intent='action_unavailable',answer='اقدامی انجام نشد. برای پیام یا یادآور از بخش مربوط در برنامه استفاده کنید. تغییر نسخه به بررسی پزشک نیاز دارد.')
    if not prior and not interactions.mentioned(q) and not online14.concepts(q) and not cv.topic_evidence(q)[0] and (
        knowledge.is_followup(q) or cv.fold(q) in {'عوارض','عوارض چیست','برای چیست','مصرف کنم','این دارو چیه'}):
        return dict(intent='clarify',answer='منظورتان کدام دارو یا بیماری است؟')

def context(q,prior,explicit=False):
    if not prior or interactions.mentioned(q) or cv.topic_evidence(q)[0]:return q
    if not (explicit or knowledge.is_followup(q)):return q
    if online14.concepts(q):return q
    names=interactions.mentioned(prior)
    if names:return ' '.join(names[:3])+' '+q
    if prior.startswith(('http://','https://')) or online14.clinical_search.PRIVATE.search(prior):return q
    return prior[:350]+' '+q

def checks(q,response):
    text=response['answer']
    sources=response.get('sources',[])
    quotes=response.get('claims',[])
    return dict(intent=classify(q),characters=len(text),sources=len(sources),
                repeats_question=text.strip().startswith(q.strip()),
                checked_excerpts=len(quotes),
                cited_claims=sum(c.get('source') in sources and c.get('sentence','') in text for c in quotes))

# Resolve elliptical turns locally. Never concatenate free-form patient history
# to a provider request or infer a drug pair from a new standalone topic.
def resolve(q, previous, state):
    text=knowledge.norm(q)
    if not previous or re.search('موضوع جدید|سؤال جدید|سوال جدید',text):
        return q,None
    names=interactions.mentioned(q)
    prior=(state or {}).get('dialog_drugs') or interactions.mentioned(previous)
    pair=re.fullmatch(r'(?:و |پس )?با (?:قرص )?[^ ]+(?: هم)?(?: چی| چطور| چطوره| مشکلی داره| تداخل داره| میشه خورد| بخورم)?',text)
    timing=re.fullmatch(r'(?:صبح|شب|قبل|بعد|کی|چه وقتی|چه موقع|ناشتا|با غذا)(?: .*)?',text) and re.search('بخورمش|بخورم|مصرفش|مصرف کنم|صبح یا شب|شب یا صبح',text)
    if names and not (pair and len(names)==1 and names[0] not in prior):
        return q,None
    if not (pair or timing or knowledge.is_followup(q)):
        return q,None
    if not prior:
        return q,None
    if len(prior)>1:
        return q,dict(intent='clarify',answer='منظورتان کدام دارو است؟ لطفاً نامش را بنویسید.')
    if pair and names:
        return 'تداخل '+prior[0]+' با '+names[0],None
    if not names and (timing or knowledge.is_followup(q)) and not cv.topic_evidence(q)[0] and not online14.concepts(q):
        return prior[0]+' '+q,None
    return q,None


def normalize_query(q):
    text=knowledge.norm(q)
    if re.fullmatch(r'(?:لطفا )?(?:چجوری|چطوری|چطور|چگونه) فشار(?:مو|م رو| خونمو| خونم رو| خون رو) (?:تو|توی|در) (?:خونه|خانه|منزل) (?:بگیرم|اندازه بگیرم|اندازه گیری کنم)',text):
        return 'چگونه فشار خون را در خانه اندازه گیری کنم'
    q=re.sub(r'با (?:چی|چه داروهایی) نباید (?:بخورم|مصرف کنم)', 'تداخلات دارویی و غذایی',q)
    q=re.sub(r'\b(?:بخورمش|بخورم|میخورمش|میخورم)\b','مصرف',q)
    return q


def purpose(q):
    # Preserve ordered constraints independently of the search engine's
    # deduplicated and potentially translated bag of terms.
    cues=set('مکانیسم مکانیزم سازوکار چرا چگونه چطور چجوری چه چی کدام کدوم فرق تفاوت مقایسه بین با یا و همزمان نباید باید نیست ندارد بدون نه باعث قبل بعد غذا ناشتا صبح شب زمان مصرف عوارض تداخل تداخلات علائم خطر علت کاربرد پیشگیری درمان توضیح ساده خلاصه کامل دقیق'.split())
    return dict(intent=classify(q),constraints=[w for w in knowledge.question_terms(q) if w in cues][:32])


def join_restatements(text):
    # A trailing request for explanation modifies the preceding clause.
    return re.sub(r'[؟?؛]+\s*(?:مکانیسمش|مکانیزمش|سازوکارش|علتش|دلیلش)\s+(?:چیه|چیست|رو توضیح بده)(?=\s*[؟?؛]|\s*$)', '',text).strip()


def recall(db,uid,chat,parent,session,now,q):
    """Keep clinical state short-lived. Recover topical anchors only from this thread."""
    rows=db.execute("""SELECT id,question,state,created,session FROM assistant_turns
      JOIN assistant_detail ON turn=id WHERE uid=? AND chat=? AND
      (? IS NULL OR id<=?) AND (chat<>'' OR (session=? AND created>?) OR id=?)
      ORDER BY id DESC LIMIT 16""",(uid,chat,parent,parent,session,now-1800,parent)).fetchall()
    if not rows or (parent and rows[0]['id']!=parent):
        return None
    import json
    last=dict(rows[0])
    if last['session']!=session or last['created']<=now-1800:
        last['state']='{}'
    if parent or interactions.mentioned(q) and not re.match(r'^با ',q):
        return last
    for row in rows:
        prev=row['question']
        if re.search('موضوع جدید|سؤال جدید|سوال جدید',prev):
            break
        if interactions.mentioned(prev) or online14.concepts(prev) or cv.topic_evidence(prev)[0]:
            last['question']=prev
            break
        if not (knowledge.is_followup(prev) or re.fullmatch(
            r'(?:مرسی|ممنون|باشه|خب|بعدش|ادامه بده|بیشتر بگو|ساده تر بگو|واضح تر بگو|چرا|متوجه نشدم|میشه بیشتر توضیح بدی)',knowledge.norm(prev))):
            break
    return last


def simple_local(q,docs,online):
    if online or not docs or len(q)>95 or len(interactions.mentioned(q))>1:
        return False
    if classify(q) not in ('explain','steps') or knowledge.sensitive_question(q):
        return False
    if re.search(r'چرا|علت|مکان|سازوکار|تحلیل|خطر|باردار|کلیه|کبد|عوارض|همزمان|هم‌زمان|مقایسه|[؛]|[؟?].+\S|mechanism|why|risk',q,re.I):
        return False
    return bool(re.search(r'چیست|چیه|تعریف|کاربرد|برای چه|چطور|چگونه|what is|what are',q,re.I))
