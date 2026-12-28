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
