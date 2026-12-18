#!/usr/bin/env python3
"""Static package contract checks; this never installs or claims device success."""
import argparse, io, plistlib, subprocess, tarfile
from pathlib import Path, PurePosixPath
ROOT=Path(__file__).resolve().parents[1]
NAME='AxsIslandFolderLiquid'; BUNDLE=NAME+'Prefs'; DOMAIN='com.axs.island-folder-liquid'; VERSION='0.1.0+standalone-rh35'
def check(x,msg):
    if not x: raise SystemExit('VERIFY FAILED: '+msg)
def raw(name): return (ROOT/name).read_bytes()
def source_check():
    make=raw('Makefile').decode(); expected={
      'Hooks/'+NAME+'Hooks.m','Sources/'+NAME+'Preferences.m',
      *('Sources/'+NAME+s+'.m' for s in ('Aperture','ApertureGainMap','ApertureGlow','AperturePackageLayers','Folder')),
      *('Sources/Native/'+NAME+'Native'+s+'.m' for s in ('View','Configuration','Mesh'))}
    listed=set()
    in_files=False
    for line in make.splitlines():
        if line.startswith(NAME+'_FILES ='): in_files=True; line=line.split('=',1)[1]
        elif in_files and line.strip() and not line.lstrip().startswith('Sources/') and not line.lstrip().startswith('Hooks/'): in_files=False
        if in_files:
            for token in line.replace('\\',' ').split():
                if token.startswith(('Sources/','Hooks/')): listed.add(token)
    check(listed==expected,'Makefile must compile only the two feature routes and shared native renderer')
    check(not any(x in make for x in ('UIKit_FILES','NativeOverlay.m','Widget.m','Volume/','Keyboard/','TabBar/','Controls/')),'Unrelated feature target present')
    for f in expected: check((ROOT/f).is_file(),'Missing TU '+f)
    for p in ROOT.rglob('*.plist'):
        if '.theos-ci' in p.parts or 'packages' in p.parts: continue
        try: plistlib.loads(p.read_bytes())
        except Exception as e: check(False,f'Invalid plist {p}: {e}')
    spec=plistlib.loads(raw('Prefs/'+BUNDLE+'/Resources/Root.plist'))
    keys={x.get('key') for x in spec['items'] if x.get('key')}
    check(keys=={'enabled','folderEnabled','dynamicIslandEnabled','dynamicIslandGlowEnabled','refractionThickness','dispersion','blur'},'Unexpected settings')
    check(all(x.get('defaults')==DOMAIN for x in spec['items'] if x.get('key')),'Preference domain mismatch')
    check(plistlib.loads(raw('AxsIslandFolderLiquid.plist'))=={'Filter':{'Bundles':['com.apple.springboard']}},'SpringBoard filter mismatch')
    text='\n'.join(p.read_text(errors='ignore') for p in ROOT.rglob('*') if p.is_file() and p.suffix in ('.m','.h','.plist','.yml') and p.name!='verify_package.py')
    for old in ('com.axs.home-backdrop-glass-test','AxsHomeBackdropGlassTest','axs_homeBackdropGlassTest'):
        check(old not in text,'Old runtime identity remains: '+old)
    check('AxsIslandFolderLiquidInstallApertureGainMapHooksEarly' in raw('Hooks/'+NAME+'Hooks.m').decode(),'Early GainMap installation missing')
    check('com.axs.island-folder-liquid.preferences-changed' in text,'Isolated notification domain missing')
    print('SOURCE CONTRACTS VERIFIED (not compiled; device behavior untested)')
def package_check(path):
    info=subprocess.check_output(['dpkg-deb','-f',str(path)],text=True)
    fields=dict(line.split(': ',1) for line in info.splitlines() if ': ' in line and not line[0].isspace())
    check(fields.get('Package')==DOMAIN and fields.get('Version')==VERSION,'Package identity/version mismatch')
    check(fields.get('Architecture')=='iphoneos-arm64e','Wrong architecture')
    data=subprocess.check_output(['dpkg-deb','--fsys-tarfile',str(path)])
    with tarfile.open(fileobj=io.BytesIO(data),mode='r:') as tf:
        names={str(PurePosixPath(m.name)) for m in tf.getmembers()}
        check(any(n.endswith('/'+NAME+'.dylib') for n in names),'Missing standalone dylib')
        check(not any(n.endswith('/'+NAME+'UIKit.dylib') for n in names),'Unexpected UIKit dylib')
        check(not any('/source/' in n or n.endswith(('.m','.o')) for n in names),'Unexpected source/object payload')
        for n in names:
            if n.endswith('/'+NAME+'.plist'):
                p=next(m for m in tf.getmembers() if str(PurePosixPath(m.name))==n)
                check(plistlib.loads(tf.extractfile(p).read())=={'Filter':{'Bundles':['com.apple.springboard']}},'Wrong injection filter')
    print('PACKAGE STRUCTURE VERIFIED:',path.name)
    print('NOT INSTALLED; runtime and visual behavior unverified')
def main():
    ap=argparse.ArgumentParser(); ap.add_argument('package',nargs='?'); ap.add_argument('--source-only',action='store_true'); a=ap.parse_args()
    check(a.source_only != (a.package is not None),'Choose --source-only or a package')
    source_check()
    if a.package: package_check(Path(a.package))
if __name__=='__main__': main()
