#!/usr/bin/env python3
"""RH29 isolated early-GainMap integration; not device or visual proof."""
from pathlib import Path
import hashlib, json
ROOT=Path(__file__).resolve().parents[1]
N='AxsHomeBackdropGlassTest'
def sha(text): return hashlib.sha256(text.encode() if isinstance(text,str) else text).hexdigest()
def require(ok,message):
    if not ok: raise AssertionError(message)
def read(path): return (ROOT/path).read_text()
def main():
    baseline=json.loads(read('ci/rh27-baseline.json'))
    # Enumerated RH28 integration only. All other baseline hashes stay frozen.
    permitted={
        'Headers/'+N+'Preferences.h', 'Headers/'+N+'Aperture.h',
        'Headers/'+N+'AperturePackageLayers.h', 'Hooks/'+N+'Hooks.m',
        'Sources/'+N+'Preferences.m', 'Makefile',
        'Prefs/'+N+'Prefs/Resources/Root.plist',
        'Prefs/'+N+'Prefs/Resources/'+N+'Root.plist'}
    frozen=0
    for path,wanted in baseline['unchanged_files'].items():
        if path in permitted: continue
        require(sha((ROOT/path).read_bytes())==wanted,'Frozen source changed: '+path)
        frozen+=1
    view=read('Sources/Native/'+N+'NativeView.m')
    aperture=read('Sources/'+N+'Aperture.m')
    gain=read('Sources/'+N+'ApertureGainMap.m')
    glow=read('Sources/'+N+'ApertureGlow.m')
    flag=N+'Native_apertureOriginalSemantics'
    generic=view[view.index('- (BOOL)axs_homeBackdropNativeReady {'):]
    require(sha(generic)==baseline['generic_facade_tail_sha256'],'Generic ready/update/rebuild semantics changed')
    start=view.index('    NSString *prefix=@"'+N+'Native.cornerRadius.";')
    end=view.index('    self.'+N+'Native_backdropLayer.frame=bounds;',start)
    generic_corner=view[start:end]
    require(generic_corner.endswith('    }\n'),'Aperture-only branch closing missing')
    require(sha(generic_corner[:-6])==baseline['generic_corner_loop_sha256'],'Generic corner token loop changed')
    start=view.index('    if (self.'+flag+') {')
    original_loop=view[start:view.index('    } else {',start)]
    for token in ('if ([to animationForKey:key]) continue;', 'rangeOfString:@"cornerRadius"', '[path isEqualToString:@"cornerRadius"]', '[to addAnimation:[animation copy] forKey:key]'):
        require(token in original_loop,'Original animation condition missing: '+token)
    require('Token' not in original_loop and 'hasPrefix:' not in original_loop,'Native token gate leaked into Aperture')
    start=view.index('- (BOOL)axs_homeBackdropUpdateApertureForHost:')
    update=view[start:view.index('- (BOOL)axs_homeBackdropNativeReady {',start)]
    require('self.layer.hidden' not in update and 'axs_homeBackdropNativeReady' not in update,'Aperture update still hides on readback')
    for token in ('foregroundView.hidden = YES','foregroundView.alpha = 0.0'):
        require(token in update,'Aperture-only foreground ownership missing: '+token)
    require('apertureOriginalSemantics = YES;' in aperture,'Aperture opt-in absent')
    require('axs_homeBackdropNativeReady' not in aperture and N+'ApertureReady' not in aperture,'Aperture readiness teardown remains')
    require('axs_homeBackdropUpdateForHost:' not in aperture,'Aperture calls generic hide facade')
    require('axs_homeBackdropUpdateApertureForHost:host style:1' in aperture,'Specialized facade unused')
    require('glass.hidden = inactive;' in aperture,'Inactive visibility owner missing')
    require('^id(' not in gain,'Initializer is still a default +0 block')
    require(gain.count('ns_returns_retained')==2,'Initializer +1 ABI missing on function/type')
    require('return (IMP)'+N+'ApertureGainMapInitWithFrame;' in gain,'Retained C IMP unused')
    require('if (slot->kind != '+N+'ApertureGainMapInitFrame)\n            imp_removeBlock(replacement);' in gain,'C IMP passed to block cleanup')
    require('ApertureFollowupCapacity = 32;' in aperture and 'ApertureDrainLimit = 32;' in aperture,'Finite queue limits absent')
    for token in ('ApertureApplyHostAppearance','host.clipsToBounds = YES','layer.masksToBounds = YES',
                  'ApertureGlowUpdate(','ApertureGlowRemove(','atIndex:glassIndex',
                  'ApertureCompositionLogLimit = 24','ApertureLogComposition('):
        require(token in aperture,'Missing RH28 isolated contract: '+token)
    for token in ('GlowWidth = 240.0','GlowHeight = 72.0','GlowSpread = 120.0','GlowPower = 1.55'):
        require(token in glow,'Original Glow geometry/falloff missing: '+token)
    require('GainMapSnapshotLimit = 32' in gain,'GainMap log budget missing')
    hooks=read('Hooks/'+N+'Hooks.m')
    constructor=hooks.split('__attribute__((constructor))',1)[1]
    require(constructor.index('InstallApertureGainMapHooksEarly()') < constructor.index('dispatch_async'),
            'RH29 GainMap layerClass hook is not installed before main-queue deferral')
    require('GAINMAP_EARLY_INSTALL' in gain and 'GAINMAP_LAYERCLASS' in gain,
            'Early install and actual layerClass return diagnostics are missing')
    print('RH29 STATIC BOUNDARY PASS:',frozen,'frozen baseline files; early layerClass hook; original Glow/host shape/foreground and bounded diagnostics')
    print('SOURCE CONTRACT ONLY; visual behavior and hard-black-block ownership remain unverified')
if __name__=='__main__': main()
