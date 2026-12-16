import base64, json, os, subprocess, urllib.error, urllib.request
from pathlib import Path
repo='hech666/axs-liquid-factory-test'
published_base='27b5f2aeeb10debef3d0ac71ea7aaee691681659'
initial_remote_commit='67cfb83d827cf20731e4236ee74fce92978f30e8'
local_base='d19bd0e25372c7cb01a547ae4e75092fd8824411'
head=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip()
root=Path('/var/minis/workspace/axs-liquid-factory/rh27-aperture-fallback-scan')
token=os.environ['GITHUB_TOKEN']
headers={'Authorization':'Bearer '+token,'Accept':'application/vnd.github+json','X-GitHub-Api-Version':'2022-11-28','Content-Type':'application/json'}
def api(method,path,data=None):
    req=urllib.request.Request('https://api.github.com/repos/'+repo+path,method=method,headers=headers,data=None if data is None else json.dumps(data).encode())
    try:
        with urllib.request.urlopen(req,timeout=60) as r:
            raw=r.read(); return r.status,json.loads(raw) if raw else None
    except urllib.error.HTTPError as e:
        detail=e.read().decode(errors='replace')
        raise RuntimeError(f'GitHub API {method} {path}: HTTP {e.code}: {detail[:500]}')
_,published_commit=api('GET','/git/commits/'+published_base)
_,initial_commit=api('GET','/git/commits/'+initial_remote_commit)
local_tree=subprocess.check_output(['git','rev-parse',local_base+'^{tree}'],cwd=root,text=True).strip()
if published_commit['tree']['sha']!=local_tree: raise RuntimeError('Published rh26 base tree does not match local source')
_,ref_before=api('GET','/git/ref/heads/rh27-aperture-fallback-scan')
parent=ref_before['object']['sha']
_,base_commit=api('GET','/git/commits/'+initial_remote_commit)
if base_commit['tree']['sha']!=initial_commit['tree']['sha']: raise RuntimeError('Initial remote tree changed')
diff=subprocess.check_output(['git','diff','--name-status','-M',local_base,head],cwd=root,text=True).splitlines()
entries=[]; changed=[]
for line in diff:
    parts=line.split('\t')
    kind=parts[0]
    if kind.startswith('R'):
        old,new=parts[1:]; path=new
    elif kind=='D':
        path=parts[1]; entries.append({'path':path,'mode':'100644','type':'blob','sha':None}); changed.append(path); continue
    else: path=parts[1]
    content=subprocess.check_output(['git','show',head+':'+path],cwd=root)
    blob_status,blob=api('POST','/git/blobs',{'content':content.decode('utf-8'),'encoding':'utf-8'})
    entries.append({'path':path,'mode':'100644','type':'blob','sha':blob['sha']}); changed.append(path)
_,tree=api('POST','/git/trees',{'base_tree':base_commit['tree']['sha'],'tree':entries})
_,commit=api('POST','/git/commits',{'message':'rh27: trigger bounded aperture tree diagnostics','tree':tree['sha'],'parents':[parent]})
try:
    _,ref=api('POST','/git/refs',{'ref':'refs/heads/rh27-aperture-fallback-scan','sha':commit['sha']})
except RuntimeError as e:
    if 'HTTP 422' not in str(e): raise
    _,ref=api('PATCH','/git/refs/heads/rh27-aperture-fallback-scan',{'sha':commit['sha'],'force':False})
print('pushed_ref=refs/heads/rh27-aperture-fallback-scan')
print('remote_commit='+commit['sha'])
print('updated_paths='+str(len(changed)))
print('base_tree_verified='+base_commit['tree']['sha'])
# Trigger the existing macOS Theos build on the isolated branch.
_,_=api('POST','/actions/workflows/build.yml/dispatches',{'ref':'rh27-aperture-fallback-scan'})
print('workflow_dispatch=accepted')
