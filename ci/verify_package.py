#!/usr/bin/env python3
import plistlib, subprocess, sys, tarfile, tempfile
from pathlib import Path
p=Path(sys.argv[1]).resolve()
# Regression for Preferences iOS 16: this delegate callback is optional on the superclass.
source=(Path(__file__).resolve().parents[1]/'Prefs/AxsHomeBackdropGlassTestPrefs/AxsHomeBackdropGlassTestRootListController.m').read_text()
protected='if ([PSListController instancesRespondToSelector:_cmd]) {\n        [super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];\n    }'
assert protected in source, 'Optional superclass delegate callback must be guarded'
print('verified guarded superclass callback; device execution still required')
info=subprocess.check_output(['dpkg-deb','-f',str(p)],text=True)
assert 'Package: com.axs.home-backdrop-glass-test' in info
assert 'Architecture: iphoneos-arm64e' in info
with tempfile.TemporaryDirectory() as td:
 subprocess.check_call(['dpkg-deb','-x',str(p),td])
 root=Path(td)
 dylibs=list(root.rglob('AxsHomeBackdropGlassTest.dylib'))
 assert len(dylibs)==1, dylibs
 assert (dylibs[0].parent/'AxsHomeBackdropGlassTest.plist').is_file()
 prefs=list(root.rglob('AxsHomeBackdropGlassTestPrefs.bundle'))
 assert len(prefs)==1, prefs
 bundle=prefs[0]
 meta=plistlib.loads((bundle/'Info.plist').read_bytes())
 assert meta['CFBundleExecutable']=='AxsHomeBackdropGlassTestPrefs'
 spec=plistlib.loads((bundle/'Root.plist').read_bytes())
 items=spec['items'] if isinstance(spec,dict) else spec
 keys={x.get('key') for x in items if isinstance(x,dict)}
 required={'enabled','dockEnabled','quickActionsEnabled','notificationEnabled','searchPillEnabled','refractionThickness','dispersion','blur'}
 assert required<=keys,(required-keys)
 overlay=(Path(__file__).resolve().parents[1]/'Sources/AxsHomeBackdropGlassTestOverlay.m').read_text()
 hooks=(Path(__file__).resolve().parents[1]/'Hooks/AxsHomeBackdropGlassTestHooks.m').read_text()
 assert 'PLPlatterView' in overlay and 'SBBannerWindow' in overlay and 'BNContentViewController' in overlay
 assert 'SBFolderScrollAccessoryView' in overlay and 'CSQuickActionsButton' in overlay
 assert 'contentView' in overlay and 'AxsHomeBackdropGlassTestFindQuickBackdrop' in overlay
 assert 'AxsLiquidFactoryCaptureModeBackdrop' in overlay and 'AxsLiquidFactoryCaptureModeClippedBackdrop' in overlay
 assert 'preferredFramesPerSecond' in overlay and 'didMoveToWindow' in hooks
 assert 'SBSwitcherAppSuggestionBannerView' in overlay
 assert 'SBHomeScreenBackdropView' not in hooks
 overlay_root=Path(__file__).resolve().parents[1]
 glass=(overlay_root/'Sources/Factory/Core/AxsLiquidFactoryGlassView.m').read_text()
 assert 'frame=host.frame' in overlay and 'frame=host.bounds' not in overlay
 assert '[glass captureBackground]' not in overlay and 'renderStateHandler=^(BOOL ready)' in overlay
 assert glass.index('setupBufferWithWidth:width height:height') < glass.index('if (_autoCapture && captureDue)') < glass.index('[self captureBackground]')
 assert 'if (excluded) excluded.hidden = savedHidden' in glass
 assert 'waitUntilCompleted' not in glass
 assert 'axs_encodeBlurToCommandBuffer:cb' in glass
 assert 'submittedGeneration == strongSelf->_axsRenderGeneration' in glass
 bridge=(overlay_root/'Sources/Factory/Core/AxsLiquidFactoryZeroCopyBridge.m').read_text()
 assert 'CGContextClearRect' in bridge and 'if (!hasVisiblePixels) return nil' in bridge
 assert 'AxsHomeBackdropGlassTestFindQuickBackdrop(fx,0)' in overlay
 assert (bundle/'AxsHomeBackdropGlassTestPrefs').is_file()
 loaders=list(root.rglob('AxsHomeBackdropGlassTestPrefs.plist'))
 assert len(loaders)==1, loaders
 print('verified package:',p.name)
 print('verified files: tweak dylib, injection filter, preference bundle, PreferenceLoader entry')
 print('verified settings:',','.join(sorted(required)))
