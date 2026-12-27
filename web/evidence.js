const registry = data => api(data,'assistant_registry')
function show(parent,tag,text){
  const node=document.createElement(tag)
  node.textContent=text
  parent.append(node)
  return node
}
function action(parent,label,task){
  const button=show(parent,'button',label)
  button.onclick=()=>run(async()=>{
    button.disabled=true
    try {await task()} finally {button.disabled=false}
  })
}
let snapshot
function renderSources(){
  const target=el('entries')
  target.replaceChildren()
  for(const s of snapshot.sources){
    if(!JSON.stringify(s).toLowerCase().includes(el('sourceFilter').value.toLowerCase())) continue
    const node=show(target,'details','')
    show(node,'summary',s.name+' • '+s.status+' • '+(s.processed||0)+' سند')
    show(node,'p',s.categories.join('، ')+' — '+s.topics.join('، '))
    const link=show(node,'a',s.url)
    link.href=s.url
    link.rel='noreferrer'
    link.target='_blank'
    show(node,'p','دسترسی '+s.access+' • '+s.sync+' • HTTP '+(s.http||'—')+' • '+(s.error||'')+' • '+s.license+' • '+s.restriction)
    show(node,'p','روش دریافت '+(s.api||'دستی')+' • آخرین بررسی '+(s.checked||'—')+' • تاریخ دریافت '+(s.received||'—')+' • به‌روز تا '+(s.updated||'—'))
    show(node,'p','قطعه '+(s.chunks||0)+' • بردار '+(s.vectors||0))
  }
}
async function overview(){
  snapshot=await registry({action:'list'})
  const target=el('totals')
  target.replaceChildren()
  for(const x of Object.values(snapshot.stats))
    show(target,'article',x.provider+' • '+x.processed+' سند پردازش شده • '+x.active+' فعال • '+x.chunks+' قطعه • '+x.vectors+' بردار محلی')
  const coverage=show(target,'details','')
  show(coverage,'summary','پوشش فهرست منابع و وضعیت نسخه‌ها')
  show(coverage,'p','درصد منابع دارای حداقل یک سند فعال در نمایه جدید از کل ردیف‌های آن دسته است. این شاخص جامعیت علمی را اندازه نمی‌گیرد. انقضای این بسته '+snapshot.valid_until)
  for(const [name,v] of Object.entries(snapshot.coverage))
    show(coverage,'p',name+' • '+v.indexed+' از '+v.total+' ('+(100*v.indexed/v.total).toFixed(1)+'٪)')
  for(const v of snapshot.counts)show(coverage,'p',v.provider+' • '+v.status+' • '+v.total+' سند • '+v.duplicates+' تکرار')
  const checks=show(target,'details','')
  show(checks,'summary','سوابق آخرین بررسی خودکار • '+snapshot.checks.length)
  for(const v of snapshot.checks)show(checks,'p',v.key+' • '+new Date(v.checked*1000).toLocaleString('fa-IR')+' • '+(v.error||'بررسی موفق'))
  renderSources()
}
async function documents(){
  const target=el('records')
  const data=await registry({action:'documents',query:el('product').value})
  target.replaceChildren()
  show(target,'p',data.documents.length+' سند')
  for(const d of data.documents){
    const row=show(target,'article','')
    show(row,'strong',d.title+' • '+d.provider+' • '+d.status)
    show(row,'p',d.date+' • نسخه '+d.version+' • '+d.chunks+' قطعه • '+d.vectors+' بردار')
    action(row,'مشاهدهٔ قطعات',async()=>{
      const record=await registry({action:'documents',id:d.id})
      const content=show(row,'details','')
      content.open=true
      show(content,'summary','شناسه '+d.hash.slice(0,12)+' • منبع '+d.url)
      show(content,'p',JSON.stringify(record.meta)).dir='ltr'
      for(const x of record.passages){
        show(content,'strong',x.section+' #'+x.id)
        show(content,'p',x.text).dir='auto'
      }
    })
    for(const [op,label] of [['reindex','نمایه‌سازی دوباره'],d.status==='active'?['retire','غیرفعال‌سازی در نمایه جدید']:['approve','تأیید و فعال‌سازی']]){
      action(row,label,async()=>{
        if(!confirm(op==='approve'?'نسخه، مجوز و اعتبار بالینی را بررسی کرده‌اید و جایگزینی نسخه فعال را تأیید می‌کنید؟':label+'؟'))return
        await registry({action:op,id:d.id,reviewed:true})
        await overview()
        await documents()
      })
    }
  }
}
el('sourceFilter').oninput=renderSources
action(el('registryTools'),'به‌روز کردن آمار',overview)
action(el('registryTools'),'بررسی تغییرات FDA و NICE',async()=>{
  const data=await registry({action:'sync'})
  el('msg').textContent=data.started?'بررسی در پس‌زمینه آغاز شد. نسخهٔ تازه منتظر تأیید می‌ماند.':'بررسی در حال اجراست.'
})
action(el('docTools'),'جست‌وجوی اسناد',documents)
