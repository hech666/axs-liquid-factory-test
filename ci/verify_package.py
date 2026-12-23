#!/usr/bin/env python3
"""Static source/package contracts only. Never install or assert a visual PASS."""
import argparse
import io
import plistlib
import re
import struct
import subprocess
import tarfile
import tempfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]
NAME = 'AxsHomeBackdropGlassTest'
DYLIB = 'liquideffect'
BUNDLE = NAME + 'Prefs'
DOMAIN = 'com.axs.home-backdrop-glass-test'
VERSION = '0.1.35+rh35-switch-fast-thumb-no-tabbar-widget-rwb-r6-quickactions-safe-tabbar5-tapfast1'
SWITCHES = {'dockEnabled', 'quickActionsEnabled', 'notificationEnabled', 'searchPillEnabled',
            'widgetEnabled', 'folderEnabled', 'dynamicIslandEnabled', 'volumeHUDEnabled',
            'keyboardEnabled', 'switchEnabled', 'sliderEnabled', 'tabBarEnabled'}
CONTROLS = {'refractionThickness': '折射边缘宽度', 'dispersion': '折射强度', 'blur': '模糊'}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def source(relative):
    return (ROOT / relative).read_text()


def validate_spec(raw):
    spec = plistlib.loads(raw)
    items = spec['items'] if isinstance(spec, dict) else spec
    keyed = [item for item in items if isinstance(item, dict) and 'key' in item]
    by_key = {item['key']: item for item in keyed}
    check(len(keyed) == len(by_key), 'Duplicate settings keys')
    expected_keys = SWITCHES | set(CONTROLS) | {'enabled', 'dynamicIslandGlowEnabled'}
    check(set(by_key) == expected_keys, 'Settings keys changed or an unapproved control returned')
    check(by_key['enabled']['default'] is True, 'Master default changed')
    check(by_key['enabled']['label'] == '启用液态玻璃', 'Master label mismatch')
    check(spec['title'] == '液态玻璃', 'Display title mismatch')
    check(not ({'keyboardLiquidGlassEnabled', 'keyboardForceDarkModeEnabled',
                'dynamicIslandGlowAlpha', 'keyboardCornerRadius'} & set(by_key)),
          'Removed duplicate/adjustable controls returned')
    check(by_key.get('dynamicIslandGlowEnabled', {}).get('default') is True,
          'Dynamic Island glow must remain enabled by default')
    required = {'dockEnabled', 'quickActionsEnabled', 'notificationEnabled', 'searchPillEnabled',
                'widgetEnabled', 'folderEnabled', 'dynamicIslandEnabled', 'volumeHUDEnabled',
                'keyboardEnabled', 'switchEnabled', 'sliderEnabled', 'tabBarEnabled'}
    check(SWITCHES == required, 'Settings feature switch set changed')
    for key in SWITCHES:
        check(by_key[key]['default'] is False, 'Independent switch must default off: ' + key)
    for key, label in CONTROLS.items():
        item = by_key[key]
        check(item['label'] == label and item['cellClass'] == NAME + 'SliderCell', 'Wrong slider: ' + key)
        check(item['min'] == 0 and item['max'] == 1 and item['default'] == 0.5, 'Normalized storage changed')
    check(all(item['defaults'] == DOMAIN for item in keyed), 'Settings domain changed')
    return spec


def verify_sources():
    make = source('Makefile').replace('\\\n', ' ')
    match = re.search(r'^' + DYLIB + r'_FILES\s*=\s*(.*)$', make, re.M)
    check(match is not None, 'Explicit source list missing')
    files = match.group(1).split()
    expected = {'Hooks/' + NAME + 'Hooks.m', 'Sources/' + NAME + 'Preferences.m',
                'Sources/' + NAME + 'NativeOverlay.m'}
    expected |= {'Sources/Native/' + NAME + suffix + '.m'
                 for suffix in ('NativeView', 'NativeConfiguration', 'NativeMesh')}
    expected |= {'Sources/' + NAME + suffix + '.m'
                 for suffix in ('Aperture', 'AperturePackageLayers', 'ApertureGainMap', 'ApertureGlow', 'Widget', 'WidgetLiquidifyRenderer', 'Folder')}
    expected |= {'Sources/Volume/' + NAME + 'Rh15Volume.m',
                'Sources/Volume/' + NAME + 'VolumeView.m',
                'Sources/Volume/' + NAME + 'VolumeAnimations.m'}
    check(set(files) == expected and len(files) == 16, 'Unexpected translation unit set')
    check(all((ROOT / name).is_file() for name in files), 'Native source file missing')
    uikit_match = re.search(r'^' + DYLIB + r'UIKit_FILES\s*=\s*(.*)$', make, re.M)
    check(uikit_match is not None, 'UIKit source target missing')
    uikit_files = uikit_match.group(1).split()
    expected_uikit = {'Sources/' + NAME + 'UIKitEntry.m', 'Sources/' + NAME + 'UIKitPreferences.m',
                      'Sources/Keyboard/' + NAME + 'Rh15Keyboard.m',
                      'Sources/Controls/' + NAME + 'UIKitControls.m'}
    expected_uikit |= {'Sources/UIKitNative/' + NAME + 'UIKit' + suffix + '.m'
                       for suffix in ('NativeView', 'NativeConfiguration', 'NativeMesh')}
    check(set(uikit_files) == expected_uikit and len(uikit_files) == 7,
          'UIKit must include keyboard, controls, and native renderer only')
    check(all((ROOT / name).is_file() for name in uikit_files), 'UIKit source file missing')
    check('Sources/UIKitNative/' + NAME + 'UIKitNativeMesh.m_CFLAGS += -fno-objc-arc' in make,
          'UIKit mesh must use MRC')
    entry = source('Sources/' + NAME + 'UIKitEntry.m')
    for token in ('Rh15KeyboardInstall();', 'UIKitStartPreferences();', 'UIKitControlsInstall();'):
        check(token in entry, 'Missing UIKit initialization: ' + token)
    for token in ('NSExtension', 'appex', 'keyboardEnabled', 'switchEnabled',
                  'sliderEnabled', 'UIApplicationDidFinishLaunchingNotification',
                  'UIApplicationDidBecomeActiveNotification',
                  'AxsHomeBackdropGlassTestUIKitActivateEnabledModules'):
        check(token in entry, 'UIKit load-safety gate missing: ' + token)
    tabbar_match = re.search(r'^liquidassTabBar_FILES\s*=\s*(.*)$', make, re.M)
    check(tabbar_match is not None, 'Standalone LiquidAss tab-bar target missing')
    tabbar_files = tabbar_match.group(1).split()
    expected_tabbar = {'Sources/LiquidAssTabBar/Hooks/TabBar.x',
                       'Sources/LiquidAssTabBar/Shared/LGGlassKit.x',
                       'Sources/LiquidAssTabBar/Shared/LGLiveBackdropView.m',
                       'Sources/LiquidAssTabBar/Shared/LGSharedSupport.m'}
    check(set(tabbar_files) == expected_tabbar and len(tabbar_files) == 4,
          'Tab-bar target must use the verified standalone implementation')
    check(all((ROOT / name).is_file() for name in tabbar_files), 'Tab-bar source file missing')
    tabbar = '\n'.join(source(name) for name in tabbar_files)
    for token in ('LGTabBarAllowed', 'LGCreateRegisteredGlass', '%hook UITabBar',
                  '%hook UITabBarButton', 'LGTabBarSelection',
                  'com.axs.home-backdrop-glass-test', 'tabBarEnabled',
                  'AxsTabBarPortPreferencesChanged', 'liquidassprefs'):
        check(token in tabbar, 'Verified standalone tab-bar route missing: ' + token)
    check('static BOOL LGTabBarReconcileButtonFrames(UITabBar *bar)' in tabbar and
          'LGTabBarNativeLayoutInProgressKey' in tabbar and
          'LGTabBarApplyingMappedFramesKey' in tabbar and
          'NativeLayoutInProgressKey) unsignedIntegerValue]>0' in tabbar and
          'buttons.count!=bar.items.count' in tabbar and
          'LGAxsHomeBackdropGlassTestScheduleTabBarReconcile' in tabbar and
          'button.frame=mappedFrames[i].CGRectValue;' in tabbar,
          'TabBar first presentation must map complete native button frames atomically after layout')
    standalone_filter = plistlib.loads((ROOT / 'liquidassTabBar.plist').read_bytes())
    check(standalone_filter == {'Filter': {'Bundles': ['com.apple.UIKit', 'com.apple.mobilesafari'],
                                           'Executables': ['MobileSafari']}},
          'Standalone tab-bar injection filter changed')
    native = '\n'.join(source(name) for name in files + uikit_files)
    folder_path = 'Sources/' + NAME + 'Folder.m'
    without_folder = '\n'.join(source(name) for name in files + uikit_files if name != folder_path)
    controls_path = 'Sources/Controls/' + NAME + 'UIKitControls.m'
    without_bounded_animators = '\\n'.join(source(name) for name in files + uikit_files
                                  if name not in (folder_path, controls_path))
    check('CADisplayLink' not in without_bounded_animators,
          'Display-link drivers are limited to Folder and the explicit controls animator')
    controls = source(controls_path)
    for token in ('AxsHomeBackdropGlassTestUIKitControlMotionProxy',
                  '@property(nonatomic,weak) id<AxsHomeBackdropGlassTestUIKitControlMotion> owner',
                  'displayLinkWithTarget:proxy', 'axs_stopMotion', '[self.displayLink invalidate]',
                  '- (void)dealloc { [self.displayLink invalidate]; }',
                  'AxsHomeBackdropGlassTestUIKitControlInside(self,touch)',
                  '36+18*self.targetExpansion', 'CGSizeMake(54,34)', 'CGSizeMake(70,46)', '36,24'):
        check(token in controls, 'LiquidAss-style bounded control motion missing: ' + token)
    check(controls.count('[self axs_stopMotion]') >= 2,
          'Both controls must invalidate their display links during restoration')
    check('self.glassThumb.bounds=CGRectMake(0,0,size.width,size.height);' in controls and
          'if (geometryChanged || !self.glassReady) self.glassReady=[self.glassThumb axs_homeBackdropControlRefresh];' in controls,
          'Dynamic glass-thumb geometry animation must remain enabled')
    for token in ('AxsHomeBackdropGlassTestUIKitControlGlassConfiguration(void)',
                  '@"blurRadius":@0.0', '@"refractionStrength":@4.0',
                  '@"refractionEdgeDistance":@5.0',
                  'AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=AxsHomeBackdropGlassTestUIKitControlGlassConfiguration()'):
        check(token in controls, 'Fixed control-only optics missing: ' + token)
    check('AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=AxsHomeBackdropGlassTestUIKitGlassConfiguration()' not in controls,
          'Control thumb must not inherit global liquid slider settings')
    check('self.tapExpanded=YES; self.expandedUntil=CACurrentMediaTime()+0.38;' in controls and
          'dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.39*NSEC_PER_SEC))' in controls,
          'Tap hold and delayed callback must remain synchronized at 0.38s')
    check('CGFloat size=(self.dragging?0.25:(self.AxsHomeBackdropGlassTestUIKit_tapScaleMotion?0.17:0.15))*factor;' in controls and
          'self.AxsHomeBackdropGlassTestUIKit_tapScaleMotion=tap;' in controls and
          'if (self.targetExpansion==0.0) self.AxsHomeBackdropGlassTestUIKit_tapScaleMotion=NO;' in controls,
          'Faster easing applies only to tap expansion and its return; drag remains 0.25')
    for token in ('self.targetExpansion=self.dragging?1.0:0.0;',
                  'self.targetExpansion=(self.dragging || self.tapExpanded || CACurrentMediaTime()<self.expandedUntil)?1.0:0.0;',
                  'self.tapExpanded=YES; self.expandedUntil=CACurrentMediaTime()+0.38;',
                  'dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.39*NSEC_PER_SEC))',
                  'CGFloat size=(self.dragging?0.25:(self.AxsHomeBackdropGlassTestUIKit_tapScaleMotion?0.17:0.15))*factor;',
                  'self.AxsHomeBackdropGlassTestUIKit_tapScaleMotion=tap;',
                  'self.targetExpansion=1.0; self.targetThumbSize=CGSizeMake(70,46);',
                  'BOOL hideWhiteThumb=self.tapExpanded || self.targetExpansion>0.0;',
                  'self.contractedThumb.hidden=self.contractedThumb.alpha<0.01;',
                  'strongSelf.tapExpanded=NO; strongSelf.targetExpansion=0; strongSelf.targetThumbSize=CGSizeMake(36,24); strongSelf.expandedUntil=0;',
                  'self.pressed=NO; self.dragging=NO; self.moved=NO;',
                  'self.pressed=NO; self.dragging=NO; self.tapExpanded=NO; self.moved=NO;'):
        check(token in controls, 'Switch click-expansion/white-thumb visibility contract missing: ' + token)
    check('self.targetThumbSize=CGSizeMake(70,46)' in controls and 'strongSelf.targetThumbSize=CGSizeMake(36,24)' in controls,
          'Larger click thumb and restoration size missing')
    for forbidden in ('AxsHomeBackdropGlassTestKeyboardGlassView', 'VolumeKeyboardRenderer',
                      'TabBarRendererError', 'LTBSourceGlassRenderer', 'Liquidify.dylib',
                      'MSFindSymbol', 'dlopen(', 'MTLCreateSystemDefaultDevice',
                      'renderInContext:', 'drawViewHierarchyInRect:', 'AVPlayer', 'NSTimer'):
        check(forbidden not in native, 'Old renderer/capture/media dependency returned: ' + forbidden)
    native_uikit_header = source('Sources/UIKitNative/' + NAME + 'UIKitNativeView.h')
    check('@interface ' + NAME + 'UIKitNativeView' in native_uikit_header,
          'UIKit renderer must have isolated ObjC class name')
    uikit_filter = plistlib.loads((ROOT / (DYLIB + 'UIKit.plist')).read_bytes())
    check(uikit_filter == {'Filter': {'Bundles': ['com.apple.UIKit']}}, 'UIKit filter contract changed')
    uikit_preferences = source('Sources/' + NAME + 'UIKitPreferences.m')
    for token in ('#import <roothide.h>', 'rootfs(logicalPath)', 'jbroot(logicalPath)',
                  'if (!snapshot[key] && disk[key])'):
        check(token in uikit_preferences, 'Cross-process preference fallback missing: ' + token)
    keyboard = source('Sources/Keyboard/' + NAME + 'Rh15Keyboard.m')
    check('return 30.0;' in keyboard and 'keyboardCornerRadius' not in keyboard,
          'Keyboard corner radius must remain fixed at 30 without a preference')
    for token in ('NSUInteger budget=512;', 'NSUInteger budget=256;',
                  '!AxsHomeBackdropGlassTestRh15KeyboardEnabled()',
                  'AxsHomeBackdropGlassTestRh15KeyboardScan(child,depth-1,budget)'):
        check(token in keyboard, 'Bounded/feature-gated keyboard discovery missing: ' + token)
    for token in ('NSUInteger budget=512;',
                  'ControlFeatureEnabled(@"sliderEnabled")',
                  'ControlFeatureEnabled(@"switchEnabled")'):
        check(token in controls, 'Bounded/feature-gated control discovery missing: ' + token)
    volume = source('Sources/Volume/' + NAME + 'Rh15Volume.m')
    hooks = source('Hooks/' + NAME + 'Hooks.m')
    check('../Sources/Volume/' + NAME + 'Rh15Volume.h' in hooks and
          'AxsHomeBackdropGlassTestRh15VolumeInstall();' in hooks and
          'AxsHomeBackdropGlassTestRh15VolumeRefresh();' in hooks,
          'Volume HUD must install on SpringBoard startup and foreground recovery')
    for token in ('AxsHomeBackdropGlassTestRh15VolumeScheduleReconcile',
                  'AxsHomeBackdropGlassTestRh15VolumePendingObjects',
                  'AxsHomeBackdropGlassTestRh15VolumeDrainingReconciles',
                  'dispatch_async(dispatch_get_main_queue()'):
        check(token in volume, 'Coalesced volume callback reconciliation missing: ' + token)
    animation_source = source('Sources/Volume/' + NAME + 'VolumeAnimations.m')
    check('if (a && AxsHomeBackdropGlassTestVolumeValidSize(animFrom)) return animFrom;' in animation_source,
          'Volume transition must start from current native animation geometry')
    check('copy.timeOffset=elapsed;' in animation_source and 'sourceNow' in animation_source,
          'Copied Volume animation must align to source presentation time')
    hook_table = volume.split('AxsHomeBackdropGlassTestRh15VolumeHooks[]={',1)[1].split('};',1)[0]
    required_volume_hooks = ('"MTMaterialView","setHidden:"', '"MTMaterialView","setFrame:"',
        '"MTMaterialView","setBounds:"', '"MTMaterialView","setCenter:"',
        '"SBElasticSliderMaterialWrapperView","_setContinuousCornerRadius:"',
        '"SBElasticSliderMaterialWrapperView","setContinuousCornerRadius:"',
        '"SBElasticSliderMaterialWrapperView","layoutSublayersOfLayer:"',
        '"SBElasticSliderView","setContinuousSliderCornerRadius:"',
        '"SBElasticSliderView","layoutSublayersOfLayer:"',
        '"SBElasticVolumeSliderView","setContinuousSliderCornerRadius:"',
        '"SBElasticVolumeSliderView","layoutSublayersOfLayer:"',
        '"_CCUIBaseSliderContentView","layoutSublayersOfLayer:"')
    check(all(token in hook_table for token in required_volume_hooks), 'Original Volume callback coverage missing')
    for token in ('HookBool', 'HookCGFloat', 'HookCGRect', 'HookCGPoint',
                  'strcmp(arg,@encode(CGRect))', 'strcmp(arg,@encode(CGPoint))'):
        check(token in volume, 'Typed Volume trampoline ABI check missing: ' + token)
    for token in ('VolumeWrapperForMaterial(material)', 'VolumeHUDRootForMaterial(material)',
                  'VolumeEligibleMaterial(material)', 'materialIndex+1==rootIndex',
                  'VolumePrepareNativeShape(state,parent,plan.toRadius)',
                  'VolumeReconcileMaterialTree(wrapper)', 'axs_homeBackdropVolumeUpdate',
                  'axs_homeBackdropVolumeConfigureDirectionalBorder',
                  'AxsHomeBackdropGlassTestVolumeBuildMotionPlan',
                  'AxsHomeBackdropGlassTestVolumeApplyMotionPlan',
                  'AxsHomeBackdropGlassTestVolumeRestoreMotionTree',
                  'AxsHomeBackdropGlassTestRh15VolumeHiddenSnapshot(object)',
                  'candidate.superview', 'parent==wrapper',
                  'SBElasticSliderMaterialWrapperView',
                  'SBElasticSliderView', 'SBElasticVolumeSliderView',
                  'fabs(child.width-reference.width)<=1.0',
                  'fabs(child.height-reference.height)<=1.0'):
        check(token in native, 'Original Volume material/renderer route missing: ' + token)
    check('axs_homeBackdropNativeReady' not in volume, 'Volume must not use generic readiness teardown')
    check('VolumeSetHiddenOwned(primarySnapshot,YES)' in volume, 'Original primary stock material suppression missing')
    competitor_start = volume.index('static BOOL AxsHomeBackdropGlassTestRh15VolumeCompetes(')
    competitor_end = volume.index('static void AxsHomeBackdropGlassTestRh15VolumeCleanup(', competitor_start)
    competitor_filter = volume[competitor_start:competitor_end]
    check('candidate.superview' in competitor_filter and 'parent==wrapper' in competitor_filter,
          'Original Volume wrapper-parent qualification missing')
    check('AxsHomeBackdropGlassTestRh15VolumeIsKind(wrapper,@"SBElasticSliderMaterialWrapperView")' in competitor_filter,
          'Original competitor loop must be limited to elastic material wrapper')
    check('AxsHomeBackdropGlassTestRh15VolumeCropExcluded' not in competitor_filter,
          'Crop exclusion must not broaden competitor material suppression')
    check('reference=parent.bounds.size' in competitor_filter,
          'Original competitor sizes must use the immediate parent, not outer wrapper')
    check('fabs(child.width-reference.width)<=1.0' in competitor_filter and
          'fabs(child.height-reference.height)<=1.0' in competitor_filter,
          'Original Volume competitor-to-parent size predicate missing')
    check('AxsHomeBackdropGlassTestRh15VolumeCollectMaterials(wrapper)' in volume,
          'Original competitor enumeration must stay within the elastic material wrapper')
    loop_start = volume.index('for (UIView *candidate in treeMaterials)')
    loop_end = volume.index('NSMutableSet<UIView *> *retained=', loop_start)
    check('CropExcluded' not in volume[loop_start:loop_end],
          'Crop exclusion must not bypass the competitor predicate')
    check('material.frame' in volume, 'Original material frame anchor missing')
    check(not (ROOT / 'Sources' / 'TabBar').exists(), 'Removed feature sources returned')
    native = '\n'.join(source(name) for name in files)
    frameworks = re.search(r'^' + DYLIB + r'_FRAMEWORKS\s*=\s*(.*)$', make, re.M)
    check(frameworks and set(frameworks.group(1).split()) ==
          {'UIKit', 'Foundation', 'CoreFoundation', 'CoreGraphics', 'CoreImage', 'QuartzCore'}, 'Framework boundary changed')
    check('Sources/Native/' + NAME + 'NativeMesh.m_CFLAGS += -fno-objc-arc' in make, 'Mesh must use MRC')
    check(DYLIB + '_CFLAGS = -fobjc-arc' in make, 'Other translation units must use ARC')
    native = '\n'.join(source(name) for name in files)
    check('CABackdropLayer' in native and 'CAFilter' in native, 'Native CA capability checks missing')
    public_view = source('Sources/Native/' + NAME + 'NativeView.h')
    check('axs_homeBackdropCreateWithFrame' in public_view, 'Nullable native factory API missing')
    for token in ('MTLCreateSystemDefaultDevice', 'captureBackground]', 'renderInContext:',
                  'drawViewHierarchyInRect:', 'preferredFramesPerSecond',
                  'captureInterval', '#import <Metal'):
        check(token not in native, 'Legacy render/capture path in native target: ' + token)
    mesh = source('Sources/Native/' + NAME + 'NativeMesh.m')
    check('#if __has_feature(objc_arc)' in mesh and '#error' in mesh, 'Mesh ARC rejection guard missing')
    hooks = source('Hooks/' + NAME + 'Hooks.m')
    routes = source('Headers/' + NAME + 'OriginalRoutes.h')
    aperture = source('Sources/' + NAME + 'Aperture.m')
    aperture_package = source('Sources/' + NAME + 'AperturePackageLayers.m')
    widget = source('Sources/' + NAME + 'Widget.m')
    widget_renderer = source('Sources/' + NAME + 'WidgetLiquidifyRenderer.m')
    widget_policy = source('Headers/' + NAME + 'WidgetLiquidifyRectPolicy.h')
    folder = source('Sources/' + NAME + 'Folder.m')
    preferences = source('Sources/' + NAME + 'Preferences.m')
    uikit_entry = source('Sources/' + NAME + 'UIKitEntry.m')
    check('AxsHomeBackdropGlassTestUIKitProcessIsWidgetRenderer()' in uikit_entry,
          'Generic UIKit modules must stay out of chronod/WidgetRenderer')
    for token in ('com.apple.chronod', 'com.apple.chrono.WidgetRenderer-',
                  'CHUISWidgetScene', 'CHUISAvocadoWindowScene',
                  'liquideffect_widgetShouldClearBackground',
                  'liquideffect_widgetDidSkipFirst', 'liquideffect_widgetDidSkipFirstN',
                  'liquideffect_widgetBundleIdentifier', 'widgetExcludedBundleIdentifiers',
                  'AxsLWidgetBundleIsExempt', 'UIHostingView',
                  'major >= 17', 'major >= 16', 'CGRectZero',
                  'AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge',
                  'AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero'):
        check(token in widget_renderer, 'Missing Liquidify-scoped Widget renderer contract: ' + token)
    for token in ('UIKB', 'UIKeyboard', 'UIInputSet', 'UITextEffects',
                  'UIRemoteKeyboard', 'UIPeripheralHost', 'SBWidgetIcon'):
        check(token in widget_renderer, 'Missing Liquidify renderer exclusion: ' + token)
    for token in ('_updatePersistedSnapshotContent', '_updatePersistedSnapshotContentIfNecessary',
                  'slot->suppressWhenReady = YES', 'CHUISWidgetHostViewController'):
        check(token in source('Sources/' + NAME + 'Widget.m'),
              'RWB-compatible host/snapshot lifecycle missing: ' + token)
    check('slot->integerReturn=NO;' in source('Sources/' + NAME + 'Widget.m'),
          'Widget host background update must use the RWB void ABI')
    for token in ('AxsHomeBackdropGlassTestWidgetShouldSuppressRWBHostUpdate',
                  'directRWBHost', 'slot->suppressWhenReady && NSThread.isMainThread'):
        check(token in source('Sources/' + NAME + 'Widget.m'),
              'RWB direct CHUISWidgetHost suppression missing: ' + token)
    for token in ('/var/mobile/Library/Preferences/com.axs.home-backdrop-glass-test.plist',
                  'AxsLWidgetPreferenceValues', 'rendererDefaults',
                  'AxsHomeBackdropGlassTestWidgetApplyRWBMaterialMask',
                  'SBHWidgetStackViewController', 'WGWidgetListItemViewController'):
        check(token in widget_renderer or token in source('Sources/' + NAME + 'Widget.m'),
              'RWB iOS16 integration missing: ' + token)
    for token in ('width > 150.0', 'height > 150.0', 'majorVersion >= 17',
                  'majorVersion >= 16', 'ordinal == 2 || ordinal >= 4'):
        check(token in widget_policy, 'RWB-compatible RBShape policy mismatch: ' + token)
    check('if (self.opaque) self.opaque = NO;' in widget_renderer,
          'iOS 17 widget RBLayer must clear opaque before display')
    check('AxsLWidgetIsHostingView(view) || AxsLWidgetIsExcludedView(view)' in widget_renderer and
          'AxsLWidgetOriginalLayerDisplay)(self, _cmd);' in widget_renderer and
          'AxsLWidgetOriginalShapeSetRect)(self, _cmd, forwarded);' in widget_renderer,
          'Widget renderer must preserve original hosts/content and always chain originals')
    check('rwb_shouldHideBackground' not in widget_renderer and
          'rwb_didSkipFirst' not in widget_renderer,
          'Third-party RemoveWidgetBackground thread markers must not be reused')
    widget_policy_test = ROOT / 'ci/test_widget_liquidify_rect_policy.c'
    check(widget_policy_test.is_file(), 'Missing Liquidify Widget rect policy regression test')
    with tempfile.TemporaryDirectory(prefix='liquidify-widget-policy-') as temporary:
        test_binary = Path(temporary) / 'widget-rect-policy'
        compile_result = subprocess.run(['clang', '-std=c11', '-Wall', '-Wextra', '-Werror',
                                         str(widget_policy_test), '-lm', '-o', str(test_binary)],
                                        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        check(compile_result.returncode == 0,
              'Widget policy test compile failed: ' + compile_result.stderr)
        run_result = subprocess.run([str(test_binary)], stdout=subprocess.PIPE,
                                    stderr=subprocess.PIPE, text=True)
        check(run_result.returncode == 0,
              'Widget policy regression failed: ' + run_result.stderr)

    native_overlay = source('Sources/' + NAME + 'NativeOverlay.m')
    check('[NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]' in hooks,
          'SpringBoard-only hooks must not run inside chronod/WidgetRenderer')
    check('AxsLWidgetProcessIsRenderer()' in widget_renderer,
          'Liquidify Widget route must be renderer-process gated')
    for token in ('AxsHomeBackdropGlassTestInstallApertureHooks();',
                  'AxsHomeBackdropGlassTestInstallAperturePackageLayerHooks();',
                  'AxsHomeBackdropGlassTestInstallWidgetHooks();',
                  'AxsHomeBackdropGlassTestInstallFolderHooks();'):
        check(token in hooks, 'Missing bounded route installation: ' + token)
    for token in ('AxsHomeBackdropGlassTestRefreshAperture();',
                  'AxsHomeBackdropGlassTestRefreshAperturePackageLayers();',
                  'AxsHomeBackdropGlassTestRefreshWidgets();',
                  'AxsHomeBackdropGlassTestRefreshFolders();'):
        check(token in native_overlay, 'Missing activation/preferences refresh: ' + token)
    for token in ('SBSystemApertureViewController','SBSystemApertureContainerView',
                  '_SBSystemApertureMagiciansCurtainView','dynamicIslandEnabled'):
        check(token in aperture, 'Missing confirmed Aperture route: ' + token)
    for token in ('CHUISAvocadoHostViewController','CHUISWidgetHostViewController',
                  'SBHWidgetViewController','SBHWidgetStackViewController',
                  'WGWidgetListItemViewController','widgetEnabled'):
        check(token in widget, 'Missing confirmed Widget route: ' + token)
    for token in ('SBFolderBackgroundView','SBFolderIconImageView',
                  'SBFolderIconZoomAnimator','folderEnabled'):
        check(token in folder, 'Missing confirmed Folder route: ' + token)
    for key in ('widgetEnabled','folderEnabled','dynamicIslandEnabled'):
        check(key in preferences, 'Missing preference snapshot key: ' + key)
    for token in ('originalViewHidden','originalLayerHidden','appliedViewHidden',
                  'appliedLayerHidden','AxsHomeBackdropGlassTestApertureSetHidden(state, material)'):
        check(token in aperture, 'Aperture view/layer restoration contract missing: ' + token)
    check('AxsHomeBackdropGlassTestApertureApplySafe' in aperture and
          'AxsHomeBackdropGlassTestApertureReconciling = YES;' in aperture and
          'AxsHomeBackdropGlassTestApertureNeutralize' in aperture and
          'AxsHomeBackdropGlassTestApertureNeutralize(state, container)' in aperture and
          'AxsHomeBackdropGlassTestApertureNeutralize(state, host)' in aperture and
          'insertSubview:glass atIndex:glassIndex' in aperture and 'NSUInteger glassIndex = (glow && glow.superview == host) ? 1U : 0U;' in aperture and
          'settings.enabled && settings.dynamicIslandEnabled' not in aperture.split(
              'static void AxsHomeBackdropGlassTestApertureInstallOnMain(void)')[1].split(
              'void AxsHomeBackdropGlassTestInstallApertureHooks')[0],
          'Aperture safe refresh, original 2e248 neutralization, and off-state later-install contract missing')
    check('AxsHomeBackdropGlassTestFolderShouldSuppress' not in folder and
          '((void(*)(id,SEL,BOOL))slot->original)(obj,slot->selector,value);' in folder and
          'AxsHomeBackdropGlassTestFolderSuppress(root,s,&preflightBudget,NO)' in folder and
          'AxsHomeBackdropGlassTestFolderSuppress(root,s,&budget,YES)' in folder and
          'phaseReady=[glass axs_homeBackdropNativeReady]' in folder,
          'Folder native visibility must wait for ready glass and preserve incoming setHidden')
    final_folder_update = folder.rfind('[glass axs_homeBackdropUpdateForHost:glass style:1];')
    check(final_folder_update >= 0 and
          'phaseReady=[glass axs_homeBackdropNativeReady]' in folder[final_folder_update:] and
          'if (!phaseReady || !AxsHomeBackdropGlassTestFolderSuppress(root,s,&budget,YES))' in folder[final_folder_update:],
          'Folder final glass update must restore native material on failure')
    folder_suppress=folder.split('static BOOL AxsHomeBackdropGlassTestFolderSuppress',1)[1].split('static CGFloat AxsHomeBackdropGlassTestFolderRadius',1)[0]
    check(0<=folder_suppress.find('r.installed=YES;')<folder_suppress.find('v.hidden=YES;'), 'Folder must journal before hide')
    for token in ('@property(nonatomic,weak) id animator;',
                  'if (CACurrentMediaTime()-self.startTime>2.0)',
                  'displayLinkWithTarget:AxsHomeBackdropGlassTestFolderCornerDriver',
                  'forMode:NSRunLoopCommonModes',
                  'AxsHomeBackdropGlassTestFolderStopCornerDriver()',
                  'AxsHomeBackdropGlassTestFolderApplyWithIconRadius',
                  '0x1.ca233a0000000p-3'):
        check(token in folder, 'Bounded original Folder corner driver contract missing: ' + token)
    check('if (!AxsHomeBackdropGlassTestFolderEnabled()) AxsHomeBackdropGlassTestFolderStopCornerDriver();' in folder,
          'Folder feature disable must stop corner driver immediately')
    check('r=material.layer.cornerRadius;' in folder and 'r=root.layer.cornerRadius;' in folder,
          'Explicit Folder radius must remain fallback behind material/root radius')
    check('AxsHomeBackdropGlassTestFolderEventAnimatorCleanup' in folder and
          'if (cleanup) AxsHomeBackdropGlassTestFolderDispatch(obj,slot->event);' in folder,
          'Folder cleanup must corner-sync before the original invalidates animator')
    check('com.apple.springboard' in widget and
          'class_addMethod(cls,selector,replacement,types)' in widget,
          'Widget route scope or inherited-method safety contract missing')
    for token in ('MTMaterialView','setBackgroundColor:','traitCollectionDidChange:',
                  'SBDockView','setBackgroundView:','SBFloatingDockPlatterView',
                  'CSQuickActionsButton','NCNotificationShortLookViewController',
                  'viewDidLayoutSubviews','NCNotificationShortLookView','didMoveToWindow',
                  'viewDidAppear:','viewForPreview','OriginalQuickHost','OriginalDockHostForRoot',
                  'OriginalRouteForHost','OriginalRouteEnabled','OriginalUnwrapIMP',
                  'NSBundleDidLoadNotification','MaximumInstallEvents = 10'):
        check(token in hooks + routes, 'Original route hook contract missing: ' + token)
    for token in ('setSelected:', 'setHighlighted:', '_updateBackground', 'didMoveToSuperview',
                  'UIVisualEffectView'):
        check(token not in hooks, 'Unverified/non-original root hook found: ' + token)
    check('dispatch_after' not in hooks and 'NSTimer' not in hooks, 'No hook retry/frame timers')
    check('class_addMethod(cls,selector' in hooks, 'Must not modify inherited UIView method')
    header = source('Headers/' + NAME + 'Overlay.h')
    for api in ('ReconcileDockMaterial', 'RemoveDockMaterialOverlay', 'ScanDockMaterials',
                'RefreshAllHosts', 'ReconcileSubtree'):
        check(NAME + api in header, 'Public overlay API missing: ' + api)
    controller = source('Prefs/' + BUNDLE + '/' + NAME + 'RootListController.m')
    protected = 'if ([PSListController instancesRespondToSelector:_cmd]) {\n        [super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];\n    }'
    check(protected in controller, 'Optional superclass callback must remain guarded')
    resources = ROOT / 'Prefs' / BUNDLE / 'Resources'
    raw = (resources / 'Root.plist').read_bytes()
    check(raw == (resources / (NAME + 'Root.plist')).read_bytes(), 'Preference tables must be identical')
    validate_spec(raw)
    slider = source('Prefs/' + BUNDLE + '/' + NAME + 'SliderCell.m')
    for formula in ('1.0+22.0*normalized', '40.0*normalized', '12.0*normalized'):
        check(formula in slider, 'Slider display mapping missing: ' + formula)
    hooks = source('Hooks/' + NAME + 'Hooks.m')
    native_overlay = source('Sources/' + NAME + 'NativeOverlay.m')
    check('static UIView *AxsHomeBackdropGlassTestNativeQuickBackdrop(UIVisualEffectView *effectView)' in native_overlay and
          'AxsHomeBackdropGlassTestNativeSet(s,backdrop,@"alpha",@0.0,NO)' in native_overlay and
          'UIView *content=((UIVisualEffectView *)host).contentView;' in native_overlay and
          'AxsHomeBackdropGlassTestNativeAttachmentLayer(host,route)' in native_overlay and
          'Quick Actions follows the reference plugin\'s narrow treatment' in native_overlay,
          'Quick Actions must isolate backdrop suppression and contentView glass')
    check('if (!host && previous && route==AxsHomeBackdropGlassTestOriginalRouteQuick && root.window &&\n        AxsHomeBackdropGlassTestOriginalRouteEnabled(route,settings))' in hooks,
          'Quick transition host retention missing')
    check('BOOL routeMayUnhide=' in native_overlay and
          'BOOL transientGeometry=b.size.width<=1 || b.size.height<=1;' in native_overlay and
          'if (!routeMayUnhide && (host.hidden || host.alpha<=0 || transientGeometry))' in native_overlay and
          'if (routeMayUnhide && transientGeometry) return;' in native_overlay and
          'Original 0x4c88 does not gate Quick/Search/Notification on host alpha' in native_overlay and
          'AxsHomeBackdropGlassTestNativeSet(s,host,@"hidden",@NO,NO)' in native_overlay,
          'Quick/Search/Notification must retain transient alpha while preserving Dock semantics')
    check('AxsHomeBackdropGlassTestCanRetainNotificationMaterial(view)' in hooks and
          'route==AxsHomeBackdropGlassTestOriginalRouteNone || !view.window' in hooks and
          'AxsHomeBackdropGlassTestCanRetainNotificationMaterial(host)' in native_overlay and
          's.notificationEstablished && s.glass && s.glass.layer.superlayer==host.layer' in native_overlay and
          'if ((route==AxsHomeBackdropGlassTestNativeNone || !host.window) && establishedNotification) return;' in native_overlay and
          '(s.window!=host.window && !(route==AxsHomeBackdropGlassTestNativeNotification && establishedNotification))' in native_overlay and
          'Preference refresh is an in-place reconcile.' in native_overlay and
          'AxsHomeBackdropGlassTestReconcileDockMaterial(host);' in native_overlay,
          'Preference refresh must reconcile existing attachments in place')
    check('AxsHomeBackdropGlassTestOriginalRechecks.count>=32' in hooks and
          '@property(nonatomic,weak) id object;' in hooks and
          '[AxsHomeBackdropGlassTestOriginalRechecks removeAllObjects];' in hooks and
          'pending.object==object && pending.action==slot->action' in hooks and
          'if (AxsHomeBackdropGlassTestOriginalInReconcile ||\n        AxsHomeBackdropGlassTestNativeTransactionActive())' in hooks and
          'AxsHomeBackdropGlassTestOriginalQueueRecheck(object,slot);' in hooks,
          'Per-batch bounded lifecycle recheck and nested replacement-host recovery missing')
    check('AxsHomeBackdropGlassTestOriginalNotificationBackgroundMaterialView(root)' in native_overlay and
          'material && AxsHomeBackdropGlassTestOriginalRouteForHost(material)==AxsHomeBackdropGlassTestOriginalRouteNotification' in native_overlay and
          'AxsHomeBackdropGlassTestNativeSet(s,view,@"hidden",@YES,NO)' in native_overlay and
          'AxsHomeBackdropGlassTestNativeSet(s,view,@"alpha",@0.0,NO)' in native_overlay and
          'AxsHomeBackdropGlassTestNativeSet(s,layer,@"opacity",@0.0,NO)' in native_overlay and
          'BOOL syncedCorners=' in native_overlay and
          'CollectNotificationHosts' not in native_overlay,
          'Notification dimming must follow original single-preview host, UIView hidden/alpha and corners')
    check('BOOL pending=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey)!=nil;' in native_overlay and
          '[AxsHomeBackdropGlassTestNativeNotificationRoots addObject:root]' in native_overlay,
          'Failed notification journal must stay eligible for refresh')
    control = source('control')
    check('Version: ' + VERSION in control, 'Source package version does not match verifier constant')
    print('SOURCE CONTRACTS VERIFIED (not compiled; device behavior untested)')


def verify_macho(raw, label):
    check(len(raw) >= 32 and raw[:4] == b'\xcf\xfa\xed\xfe', label + ': expected thin 64-bit Mach-O')
    cpu, subtype, _, commands, command_bytes = struct.unpack_from('<IIIII', raw, 4)
    check(cpu == 0x100000c and subtype & 0xffffff == 2, label + ': expected arm64e')
    check(command_bytes <= len(raw) - 32, label + ': truncated load commands')
    offset = 32
    for _ in range(commands):
        check(offset + 8 <= 32 + command_bytes, label + ': bad load command')
        command, size = struct.unpack_from('<II', raw, offset)
        check(size >= 8 and offset + size <= 32 + command_bytes, label + ': bad load-command size')
        if command in (0xc, 0x80000018, 0x8000001f, 0x80000023):
            check(size >= 24, label + ': bad dylib command')
            name_offset = struct.unpack_from('<I', raw, offset + 8)[0]
            check(24 <= name_offset < size, label + ': bad dylib name')
            dependency = raw[offset + name_offset:offset + size].split(b'\0')[0]
            check(not any(name in dependency for name in (b'/Metal', b'/CoreVideo', b'AxsLiquidFactory')),
                  label + ': legacy dependency ' + repr(dependency))
        offset += size
    check(offset == 32 + command_bytes, label + ': load-command length mismatch')


def verify_package(package):
    metadata = subprocess.check_output(['dpkg-deb', '-f', str(package)], text=True)
    fields = dict(line.split(': ', 1) for line in metadata.splitlines() if ': ' in line and not line[0].isspace())
    check(fields.get('Package') == DOMAIN and fields.get('Version') == VERSION, 'Wrong package/version')
    check(fields.get('Architecture') == 'iphoneos-arm64e', 'Wrong package architecture')
    check('mobilesubstrate' in fields.get('Depends', '') and 'preferenceloader' in fields.get('Depends', ''),
          'Required install dependencies missing')
    check('com.axs.liquidass.tabbar' in fields.get('Conflicts', ''),
          'Merged package must avoid duplicate loading with the standalone tab-bar tweak')
    # Inspect the data tar in memory; no install, extraction, maintainer scripts, or device changes.
    data = subprocess.check_output(['dpkg-deb', '--fsys-tarfile', str(package)])
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:') as archive:
        members = {}
        for entry in archive.getmembers():
            path = PurePosixPath(entry.name)
            check(not path.is_absolute() and '..' not in path.parts, 'Unsafe payload path')
            check(entry.isfile() or entry.isdir() or entry.issym(), 'Unsupported payload object')
            if entry.issym():
                target = PurePosixPath(entry.linkname)
                check(not target.is_absolute() and '..' not in target.parts, 'Unsafe payload symlink')
            name = str(path)
            check(name not in members, 'Duplicate payload path: ' + name)
            members[name] = entry
        def unique(suffix):
            found = [name for name in members if name == suffix or name.endswith('/' + suffix)]
            check(len(found) == 1, 'Missing/duplicate payload: ' + suffix)
            return found[0]
        def read(name):
            check(members[name].isfile(), 'Required payload is not a regular file: ' + name)
            return archive.extractfile(members[name]).read()
        dylib = unique('Library/MobileSubstrate/DynamicLibraries/' + DYLIB + '.dylib')
        dylib_raw = read(dylib)
        verify_macho(dylib_raw, NAME)
        check((NAME + 'NativeView').encode() in dylib_raw, 'Native view class absent in payload')
        check(b'AxsLiquidFactoryGlassView' not in dylib_raw, 'Legacy factory class in payload')
        injection = plistlib.loads(read(dylib[:-6] + '.plist'))
        check(injection == {'Filter': {'Bundles': ['com.apple.springboard', 'com.apple.chronod', 'com.apple.chrono.WidgetRenderer-Default', 'com.apple.chrono.WidgetRenderer-CarPlay']}}, 'Liquidify widget renderer target filter changed')
        uikit_path = unique('Library/MobileSubstrate/DynamicLibraries/' + DYLIB + 'UIKit.dylib')
        uikit_raw = read(uikit_path)
        verify_macho(uikit_raw, NAME + 'UIKit')
        check((NAME + 'UIKitNativeView').encode() in uikit_raw, 'UIKit renderer absent')
        check((NAME + 'NativeView').encode() not in uikit_raw, 'UIKit renderer class collision')
        for marker in (b'UIKBInputBackdropView', b'UIInputSetHostView', b'UIKBBackdropView'):
            check(marker in uikit_raw, 'UIKit route class absent: ' + repr(marker))
        for marker in (b'KeyboardGlassView', b'LTBSourceGlassRenderer', b'MTKView', b'AVPlayer', b'Rh23TabBar'):
            check(marker not in uikit_raw, 'Unexpected old rendering backend: ' + repr(marker))
        uikit_injection = plistlib.loads(read(uikit_path[:-6] + '.plist'))
        check(uikit_injection == {'Filter': {'Bundles': ['com.apple.UIKit']}}, 'UIKit injection mismatch')
        tabbar_path = unique('Library/MobileSubstrate/DynamicLibraries/liquidassTabBar.dylib')
        tabbar_raw = read(tabbar_path)
        verify_macho(tabbar_raw, 'LiquidAss standalone tab-bar target')
        for marker in (b'LGTabBarVibranceView', b'LGLiveBackdropView', b'UITabBarButton',
                       b'dylv.liquidglass.tabbarselect', b'com.axs.home-backdrop-glass-test.preferences-changed'):
            check(marker in tabbar_raw, 'Standalone tab-bar implementation absent: ' + repr(marker))
        tabbar_filter = plistlib.loads(read(tabbar_path[:-6] + '.plist'))
        check(tabbar_filter == {'Filter': {'Bundles': ['com.apple.UIKit', 'com.apple.mobilesafari'],
                                           'Executables': ['MobileSafari']}},
              'Standalone tab-bar target injection mismatch')
        info_path = unique('Library/PreferenceBundles/' + BUNDLE + '.bundle/Info.plist')
        bundle_path = str(PurePosixPath(info_path).parent)
        meta = plistlib.loads(read(info_path))
        check(meta['CFBundleExecutable'] == BUNDLE, 'Wrong preference executable')
        executable = bundle_path + '/' + BUNDLE
        verify_macho(read(executable), BUNDLE)
        check(members[executable].mode & 0o111, 'Preference executable lacks executable bits')
        root_raw = read(bundle_path + '/Root.plist')
        packaged_spec = validate_spec(root_raw)
        check(packaged_spec == plistlib.loads(read(bundle_path + '/' + NAME + 'Root.plist')),
              'Packaged preference tables differ')
        source_spec = plistlib.loads((ROOT / 'Prefs' / BUNDLE / 'Resources/Root.plist').read_bytes())
        check(packaged_spec == source_spec, 'Stale packaged preferences')
        loader = unique('Library/PreferenceLoader/Preferences/' + BUNDLE + '.plist')
        entry = plistlib.loads(read(loader))['entry']
        check(entry['bundle'] == BUNDLE and entry['detail'] == NAME + 'RootListController', 'Bad PreferenceLoader entry')
        check(entry['label'] == '液态玻璃', 'Loader display name mismatch')
        expected_dylibs = {DYLIB + '.dylib', DYLIB + 'UIKit.dylib', 'liquidassTabBar.dylib'}
        actual_dylibs = {PurePosixPath(n).name for n in members if n.endswith('.dylib')}
        check(actual_dylibs == expected_dylibs, 'Package must contain the main, UIKit and standalone tab-bar libraries')
        check(read(bundle_path + '/icon@2x.png') == (ROOT / 'Prefs' / BUNDLE / 'Resources/icon@2x.png').read_bytes(), 'Packaged icon mismatch')
        # Unknown source/object/legacy artifacts must not be accidentally shipped.
        check(not any(name.endswith(('.m', '.o', '.metallib')) for name in members), 'Source/object/shader artifact in payload')
    print('PACKAGE STRUCTURE VERIFIED:', package.name)
    print('NOT INSTALLED; signature trust, SpringBoard loading, appearance and animation remain UNVERIFIED')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('package', nargs='?', type=Path)
    parser.add_argument('--source-only', action='store_true')
    args = parser.parse_args()
    check(args.source_only != (args.package is not None), 'Choose --source-only OR one deb path')
    verify_sources()
    if args.package:
        verify_package(args.package.resolve())


if __name__ == '__main__':
    main()
