"""One bounded extraction process, invoked with -I; no environment credentials."""
import io
import json
from pathlib import Path
import resource
import sys

resource.setrlimit(resource.RLIMIT_CPU,(3,3))
resource.setrlimit(resource.RLIMIT_AS,(160*1024**2,)*2)
resource.setrlimit(resource.RLIMIT_FSIZE,(0,0))
sys.path.insert(0,str(Path(__file__).with_name('pypdf-7.4.2-py3-none-any.whl')))
from pypdf import PdfReader

reader=PdfReader(io.BytesIO(sys.stdin.buffer.read(1200000)),strict=True)
if reader.is_encrypted:
    sys.exit(1)
props=reader.metadata or {}
meta={key:str(props[key])[:180] for key in ('/Title','/Author','/CreationDate','/ModDate') if key in props}
body=[]
for i in range(min(5,len(reader.pages))):
    body.append(reader.pages[i].extract_text()[:4000])
    if sum(map(len,body))>=4000:
        break
print(json.dumps([meta,'\n'.join(body)[:4000]]))
