#!/usr/bin/env python3
"""RH29 source/syntax/numeric checks. Never UIKit, installed, or visual proof."""
from pathlib import Path
import hashlib, json, os, plistlib, re, shutil, subprocess, types
ROOT = Path(__file__).resolve().parents[1]
NAME = 'AxsHomeBackdropGlassTest'
ORIGINAL = Path('/var/minis/shared/liquidify/1.4.0-direct-reverse-20261204/parent-verified-46tu-candidate-20261209/reconstructed/Core/LiquidifyApertureMediaSupportRecovery.m')
OUT = ROOT / 'validation-rh29'
OUT.mkdir(exist_ok=True)
results = {}
def read(p): return (ROOT / p).read_text()
def require(ok, why):
    if not ok: raise AssertionError(why)
def run(cmd, **kwargs):
    p = subprocess.run(cmd, capture_output=True, text=True, **kwargs)
    if p.returncode: raise RuntimeError(' '.join(map(str, cmd)) + '\n' + p.stdout + p.stderr)
    return p.stdout

def boundary():
    allowed = {'Headers/'+NAME+'Preferences.h', 'Headers/'+NAME+'AperturePackageLayers.h',
        'Headers/'+NAME+'Aperture.h', 'Hooks/'+NAME+'Hooks.m',
        'Sources/'+NAME+'Preferences.m', 'Sources/'+NAME+'Aperture.m',
        'Sources/'+NAME+'ApertureGainMap.m', 'Sources/'+NAME+'AperturePackageLayers.m',
        'Sources/Native/'+NAME+'NativeView.m', 'Makefile',
        'Prefs/'+NAME+'Prefs/Resources/Root.plist',
        'Prefs/'+NAME+'Prefs/Resources/'+NAME+'Root.plist'}
    paths = run(['git','ls-tree','-r','--name-only','HEAD'], cwd=ROOT).splitlines()
    unchanged, changed = [], []
    for p in paths:
        if not (p.startswith(('Headers/','Sources/','Hooks/','Prefs/')) or p in ('Makefile', NAME+'.plist')): continue
        before = subprocess.check_output(['git','show','HEAD:'+p], cwd=ROOT)
        after = (ROOT/p).read_bytes()
        if before == after: unchanged.append(p)
        else:
            require(p in allowed, 'Unexpected source mutation: '+p)
            changed.append(p)
    p = 'Sources/Native/'+NAME+'NativeView.m'
    old = subprocess.check_output(['git','show','HEAD:'+p], cwd=ROOT).decode()
    new = read(p)
    a = '- (BOOL)axs_homeBackdropUpdateApertureForHost:'
    b = '- (BOOL)axs_homeBackdropNativeReady {'
    require(old.split(a)[0] == new.split(a)[0], 'Shared renderer changed before Aperture facade')
    require(old.split(b)[1] == new.split(b)[1], 'Generic ready/update/rebuild changed')
    results['boundary'] = {'frozen_files':len(unchanged),'expected_changed_files':changed,
                           'generic_renderer_and_facade':'unchanged'}

def contracts():
    text = read('ci/verify_package.py')
    require(text.count("'insertSubview:glass atIndex:glassIndex'")==1,
        'Expected index expression not found exactly once')
    legacy = types.ModuleType('rh28_source_contracts')
    legacy.__file__ = str(ROOT/'ci/verify_package.py')
    exec(compile(text, legacy.__file__, 'exec'), legacy.__dict__)
    legacy.VERSION = re.search(r'^Version: (.+)$',read('control'),re.M).group(1)
    legacy.verify_sources()
    for file in ('Root.plist', NAME+'Root.plist'):
        spec = legacy.validate_spec((ROOT/('Prefs/'+NAME+'Prefs/Resources/'+file)).read_bytes())
        items = {x['key']:x for x in spec['items'] if 'key' in x}
        require(items['dynamicIslandGlowEnabled']['default'] is True, 'Glow default differs')
        alpha = items['dynamicIslandGlowAlpha']
        require(alpha['default']==.92 and alpha['min']==0 and alpha['max']==1, 'Glow alpha range')
        require(alpha['cellClass']==NAME+'SliderCell', 'Wrong Glow slider class')
    aperture = read('Sources/'+NAME+'Aperture.m')
    native = read('Sources/Native/'+NAME+'NativeView.m')
    special = native.split('- (BOOL)axs_homeBackdropUpdateApertureForHost:')[1].split('- (BOOL)axs_homeBackdropNativeReady {')[0]
    for token in ('foregroundView.hidden = YES', 'foregroundView.alpha = 0.0'):
        require(token in special, 'Missing original foreground ownership: '+token)
    for token in ('ApertureApplyHostAppearance', 'ApertureGlowUpdate(', 'ApertureGlowRemove(', 'ApertureChangeHostAppearance'):
        require(token in aperture, 'Missing isolated integration: '+token)
    glow = read('Sources/'+NAME+'ApertureGlow.m')
    for token in ('GlowWidth = 240.0', 'GlowHeight = 72.0', 'GlowSpread = 120.0', 'GlowPower = 1.55',
        'pixels[offset + 3] = (uint8_t)(int64_t)rint(opacity * 255.0)', 'view.autoresizingMask = (UIViewAutoresizing)0x25',
        'sameImage || !sameHost', 'CGBitmapContextCreate'):
        require(token in glow, 'Original Glow rendering/layout missing: '+token)
    gainmap = read('Sources/'+NAME+'ApertureGainMap.m')
    hooks = read('Hooks/'+NAME+'Hooks.m')
    constructor = hooks.split('__attribute__((constructor))',1)[1]
    require(constructor.index('InstallApertureGainMapHooksEarly()') < constructor.index('dispatch_async'),
        'GainMap layerClass hooks must install before main-queue deferral')
    require('AxsHomeBackdropGlassTestInstallApertureGainMapHooksEarly(void)' in gainmap and
        'GAINMAP_LAYERCLASS receiver=' in gainmap and 'parentSubviewIndex=%lu' in gainmap,
        'Missing early hook entry, layerClass return trace, or live visibility/z-order diagnostics')
    results['contracts'] = 'RH29 early GainMap hook order and bounded visibility/z-order trace PASS; original Glow contracts preserved'

def numeric():
    cc = shutil.which('cc') or shutil.which('clang') or shutil.which('gcc')
    require(cc, 'No native C compiler for extracted-function differential check')
    old = ORIGINAL.read_text()
    new = read('Sources/'+NAME+'ApertureGlow.m')
    def function(text, name):
        m = re.search(r'static double '+re.escape(name)+r'\(.*?\n\}',text,re.S)
        require(m, 'Function extraction failed: '+name)
        return m.group(0)
    c = '#include <math.h>\n#include <stdio.h>\n#include <string.h>\n#include <stdint.h>\ntypedef int BOOL;\n'
    c += function(old,'AMLower')+'\n'+function(old,'AMSignedDistance')+'\n'
    c += function(new,NAME+'ApertureGlowLower')+'\n'+function(new,NAME+'ApertureGlowSignedDistance')+'\n'
    c += '''int main(void) { unsigned long cases=0; uint32_t seed=28;
for(int s=1;s<=3;s++) { double hw=120.*s,hh=36.*s,r=fmin(hh*1.32,hw*.5);
for(int i=0;i<100000;i++) { seed=1664525u*seed+1013904223u; double x=(seed/4294967295.)*(hw+120.*s);
seed=1664525u*seed+1013904223u; double y=(seed/4294967295.*2.-1.)*(hh+120.*s);
double a=AMSignedDistance(x,y,hw,hh,r),b=AxsHomeBackdropGlassTestApertureGlowSignedDistance(x,y,hw,hh,r);
if(memcmp(&a,&b,sizeof(double))) {fprintf(stderr,"distance mismatch\\n");return 1;} cases++;
}} printf("extracted original/port signed-distance exact matches: %lu\\n",cases); return 0; }
'''
    src = OUT/'glow-distance-differential.c'
    src.write_text(c)
    binary = OUT/'glow-distance-differential'
    run([cc,'-std=c11','-O2','-ffp-contract=off',str(src),'-lm','-o',str(binary)])
    results['numeric'] = run([str(binary)]).strip()

def syntax():
    clang='/var/minis/shared/toolchains/arm64e-modern/clang++'
    sdk='/var/minis/shared/toolchains/sdks/iPhoneOS16.5.sdk'
    make=read('Makefile').replace('\\\n',' ')
    files=re.search(r'^'+NAME+r'_FILES\s*=\s*(.*)$',make,re.M).group(1).split()
    for p in files:
        mode='-fno-objc-arc' if p.endswith('NativeMesh.m') else '-fobjc-arc'
        run([clang,'-target','arm64e-apple-ios15.0','-isysroot',sdk,'-x','objective-c',mode,
             '-fblocks','-Wall','-Wextra','-Werror','-fsyntax-only','-IHeaders','-ISources/Native',p],cwd=ROOT)
    results['syntax']={'translation_units':len(files),'target':'arm64e-apple-ios15.0','warnings_as_errors':True}

try:
    boundary(); contracts(); numeric(); syntax()
    run(['git','diff','--check'],cwd=ROOT)
    results['status']='PASS_STATIC_NOT_DEVICE'
finally:
    (OUT/'verification.json').write_text(json.dumps(results,ensure_ascii=False,indent=2)+'\n')
print(json.dumps(results,ensure_ascii=False,indent=2))
