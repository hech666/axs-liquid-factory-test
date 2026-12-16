#!/usr/bin/env python3
"""Static source/package contracts only. Never install or assert a visual PASS."""
import argparse
import io
import plistlib
import re
import struct
import subprocess
import tarfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]
NAME = 'AxsHomeBackdropGlassTest'
BUNDLE = NAME + 'Prefs'
DOMAIN = 'com.axs.home-backdrop-glass-test'
VERSION = '0.1.29+rh29-aperture-gainmap-earlyhook'
SWITCHES = {'dockEnabled', 'quickActionsEnabled', 'notificationEnabled', 'searchPillEnabled',
            'widgetEnabled', 'folderEnabled', 'dynamicIslandEnabled'}
CONTROLS = {'refractionThickness': '折射边缘宽度', 'dispersion': '折射强度', 'blur': '模糊',
            'dynamicIslandGlowAlpha': '渐变浓度'}
CONTROL_DEFAULTS = {'refractionThickness': 0.5, 'dispersion': 0.5, 'blur': 0.5,
                    'dynamicIslandGlowAlpha': 0.92}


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
    check(SWITCHES | set(CONTROLS) | {'enabled'} <= set(by_key), 'Missing settings')
    check(by_key['enabled']['default'] is True, 'Master default changed')
    for key in SWITCHES:
        check(by_key[key]['default'] is False, 'Independent switch must default off: ' + key)
    check(by_key['dynamicIslandGlowEnabled']['default'] is True, 'Original Glow preference default changed')
    for key, label in CONTROLS.items():
        item = by_key[key]
        check(item['label'] == label and item['cellClass'] == NAME + 'SliderCell', 'Wrong slider: ' + key)
        check(item['min'] == 0 and item['max'] == 1 and item['default'] == CONTROL_DEFAULTS[key], 'Normalized storage changed')
    check(all(item['defaults'] == DOMAIN for item in keyed), 'Settings domain changed')
    return spec


def verify_sources():
    make = source('Makefile').replace('\\\n', ' ')
    match = re.search(r'^' + NAME + r'_FILES\s*=\s*(.*)$', make, re.M)
    check(match is not None, 'Explicit source list missing')
    files = match.group(1).split()
    expected = {'Hooks/' + NAME + 'Hooks.m', 'Sources/' + NAME + 'Preferences.m',
                'Sources/' + NAME + 'NativeOverlay.m'}
    expected |= {'Sources/Native/' + NAME + suffix + '.m'
                 for suffix in ('NativeView', 'NativeConfiguration', 'NativeMesh')}
    expected |= {'Sources/' + NAME + suffix + '.m'
                 for suffix in ('Aperture', 'ApertureGlow', 'ApertureGainMap', 'AperturePackageLayers', 'Widget', 'Folder')}
    check(set(files) == expected and len(files) == 12, 'Unexpected translation unit set')
    check(all((ROOT / name).is_file() for name in files), 'Native source file missing')
    frameworks = re.search(r'^' + NAME + r'_FRAMEWORKS\s*=\s*(.*)$', make, re.M)
    check(frameworks and set(frameworks.group(1).split()) ==
          {'UIKit', 'Foundation', 'CoreFoundation', 'CoreGraphics', 'CoreImage', 'QuartzCore'}, 'Framework boundary changed')
    check('Sources/Native/' + NAME + 'NativeMesh.m_CFLAGS += -fno-objc-arc' in make, 'Mesh must use MRC')
    check(NAME + '_CFLAGS = -fobjc-arc' in make, 'Other translation units must use ARC')
    native = '\n'.join(source(name) for name in files)
    check('CABackdropLayer' in native and 'CAFilter' in native, 'Native CA capability checks missing')
    public_view = source('Sources/Native/' + NAME + 'NativeView.h')
    check('axs_homeBackdropCreateWithFrame' in public_view, 'Nullable native factory API missing')
    for token in ('MTLCreateSystemDefaultDevice', 'captureBackground]', 'renderInContext:',
                  'drawViewHierarchyInRect:', 'CADisplayLink', 'preferredFramesPerSecond',
                  'captureInterval', '#import <Metal'):
        check(token not in native, 'Legacy render/capture path in native target: ' + token)
    mesh = source('Sources/Native/' + NAME + 'NativeMesh.m')
    check('#if __has_feature(objc_arc)' in mesh and '#error' in mesh, 'Mesh ARC rejection guard missing')
    hooks = source('Hooks/' + NAME + 'Hooks.m')
    routes = source('Headers/' + NAME + 'OriginalRoutes.h')
    aperture = source('Sources/' + NAME + 'Aperture.m')
    aperture_glow = source('Sources/' + NAME + 'ApertureGlow.m')
    aperture_gainmap = source('Sources/' + NAME + 'ApertureGainMap.m')
    aperture_package = source('Sources/' + NAME + 'AperturePackageLayers.m')
    widget = source('Sources/' + NAME + 'Widget.m')
    folder = source('Sources/' + NAME + 'Folder.m')
    preferences = source('Sources/' + NAME + 'Preferences.m')
    native_overlay = source('Sources/' + NAME + 'NativeOverlay.m')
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
    for token in ('_SBGainMapView', 'initWithFrame:', 'layoutSubviews', 'layerClass',
                  'SAUILayoutSpecifyingElementViewController',
                  '_configureTransitionShadowViewIfNecessary', '_layoutTransitionShadowView',
                  '_contentsTransitionShadowView', '_SBSystemApertureGainMapView',
                  'transform.d = 0x1.028f5c28f5c29p+0',
                  'AxsHomeBackdropGlassTestApertureFakeGainMapLayer.class'):
        check(token in aperture_gainmap, 'Missing recovered GainMap/shadow hook: ' + token)
    check('AxsHomeBackdropGlassTestInstallApertureGainMapHooks();' in aperture and
          'AxsHomeBackdropGlassTestApertureGainMapFeatureActive()' in aperture_gainmap and
          'SpringBoard' in aperture_gainmap,
          'GainMap route must be active only for the configured SpringBoard island')
    diag_helpers = aperture_package.split(
        'static NSString *AxsHomeBackdropGlassTestPackageModeName', 1)[1].split(
        'static BOOL AxsHomeBackdropGlassTestPackageEqual', 1)[0]
    for token in ('[AXS-RH25-DIAG]', 'DiagnosticSampleLimit = 8',
                  'DiagnosticLayerLimit = 24', 'HOOK_INSTALL', 'HOOK_HIT',
                  'pre-clean', 'post-clean-success', 'rootNamed', 'buttonGate',
                  'compactGate', 'contentsClass'):
        check(token in aperture_package, 'Missing bounded CAPackage runtime trace: ' + token)
    for token in ('setBackgroundColor:', 'setHidden:', 'backgroundColor =',
                  'hidden =', 'layer.contents =', 'CGDataProvider', 'CGImageGetDataProvider'):
        check(token not in diag_helpers, 'Diagnostic helper must not mutate or inspect image pixels: ' + token)
    for token in ('diagnosticCandidate = featureActive && host.window != nil',
                  'diagnosticCandidate &&',
                  'AxsHomeBackdropGlassTestPackageDiagnosticShouldSample(host)',
                  'name.length > 80', 'substringToIndex:80',
                  'NSArray<CALayer *> *children = layer.sublayers;',
                  'layer.sublayers.copy'):
        check(token not in aperture_package if token == 'layer.sublayers.copy' else token in aperture_package,
              'CAPackage trace must remain bounded, visible-host-only and name-truncated: ' + token)
    aperture_scan_helpers = aperture_package.split(
        'static NSInteger AxsHomeBackdropGlassTestDiagnosticApertureHookIndex', 1)[1].split(
        'static NSString *AxsHomeBackdropGlassTestPackageModeName', 1)[0]
    check('void AxsHomeBackdropGlassTestDiagnosticScanApertureRoot(id value, const char *eventName) {\n    @try {' in aperture_scan_helpers,
          'Diagnostic preflight must be isolated from existing visual callbacks')
    for token in ('APERTURE_HOOK_INSTALL', 'APERTURE_HOOK_HIT', 'APERTURE_SCAN',
                  'APERTURE_VIEW', 'APERTURE_PACKAGE', 'APERTURE_ROOT_LAYER', 'matches.count < 4',
                  'depth > 10', 'depth > 8', 'viewTraceBudget = 48', '!root.window',
                  'NSString *rootName = first.name.length > 80',
                  'AxsHomeBackdropGlassTestDiagnosticScanApertureRoot'):
        check(token in aperture_scan_helpers,
              'Missing bounded container-triggered fallback trace: ' + token)
    for token in ('PackageDiagnosticApertureScanLimit = 8',
                  'PackageDiagnosticApertureViewLimit = 256',
                  'PackageDiagnosticLayerLimit = 24'):
        check(token in aperture_package, 'Missing strict Aperture scan budget: ' + token)
    for token in ('setBackgroundColor:', 'backgroundColor =', 'hidden =',
                  'contents =', 'CGDataProvider', 'CGImageGetDataProvider',
                  'renderInContext:', 'drawViewHierarchyInRect:'):
        check(token not in aperture_scan_helpers,
              'Container fallback scan must not mutate layers or read image pixels: ' + token)
    check('view.hidden =' not in aperture_scan_helpers and 'view.alpha =' not in aperture_scan_helpers and
          'layer.hidden =' not in aperture_scan_helpers and 'layer.opacity =' not in aperture_scan_helpers,
          'Container fallback scan must not write UIKit or CALayer visibility')
    check('AxsHomeBackdropGlassTestDiagnosticScanApertureRoot(' in aperture and
          'container ?: root ?: (UIView *)object' in aperture and
          '"container-event"' in aperture and '"curtain-event"' in aperture and
          'AxsHomeBackdropGlassTestDiagnosticApertureEvent(' in aperture and
          'AxsHomeBackdropGlassTestDiagnosticApertureHookStatus(' in aperture,
          'Aperture controller/container/curtain callbacks must drive fallback sampling')
    for token in ('CHUISAvocadoHostViewController','CHUISWidgetHostViewController',
                  'SBHWidgetViewController','SBHWidgetStackViewController',
                  'WGWidgetListItemViewController','widgetEnabled'):
        check(token in widget, 'Missing confirmed Widget route: ' + token)
    for token in ('SBFolderBackgroundView','SBFolderIconImageView',
                  'SBFolderIconZoomAnimator','folderEnabled'):
        check(token in folder, 'Missing confirmed Folder route: ' + token)
    for key in ('widgetEnabled','folderEnabled','dynamicIslandEnabled',
                'dynamicIslandGlowEnabled','dynamicIslandGlowAlpha'):
        check(key in preferences, 'Missing preference snapshot key: ' + key)
    check('dynamicIslandGlowEnabled' in aperture and 'dynamicIslandGlowAlpha' in aperture and
          'AxsHomeBackdropGlassTestApertureGlowUpdate(' in aperture and
          'AxsHomeBackdropGlassTestApertureGlowRemove(' in aperture,
          'Aperture Glow must be preference-gated and detached on teardown')
    for token in ('GlowWidth = 240.0','GlowHeight = 72.0','GlowSpread = 120.0',
                  'GlowPower = 1.55','pixels[offset + 3]', 'CGBitmapContextCreate',
                  'view.autoresizingMask = (UIViewAutoresizing)0x25'):
        check(token in aperture_glow, 'Missing original soft-black Glow behavior: ' + token)
    for token in ('AxsHomeBackdropGlassTestDiagnosticApertureRecord', 'GAINMAP_SNAP',
                  'GAINMAP_INSTALL', 'TRANSITION_SHADOW', 'init-before-black', 'init-after-black'):
        check(token in aperture_gainmap, 'Missing bounded read-only GainMap evidence: ' + token)
    for token in ('ApertureApplyHostAppearance','host.clipsToBounds = YES',
                  'layer.masksToBounds = YES','change.appliedHostBorderWidth',
                  'ApertureLogComposition','COMPOSITION'):
        check(token in aperture, 'Missing original edge/geometry diagnostic correction: ' + token)
    check('foregroundView.hidden = YES' in source('Sources/Native/' + NAME + 'NativeView.m') and
          'foregroundView.alpha = 0.0' in source('Sources/Native/' + NAME + 'NativeView.m'),
          'Original Aperture foreground suppression missing')
    prefs_make = source('Prefs/Makefile')
    check(NAME + 'Prefs_CFLAGS = -fobjc-arc -fblocks' in prefs_make,
          'Share sheet completion blocks require explicit block compilation')
    diagnostic_store = source('Headers/AxsHomeBackdropGlassTestDiagnosticStore.h')
    store_header = diagnostic_store
    check('com.axs.home-backdrop-glass-test.diagnostics' in store_header and
          'apertureLog' in store_header and '96 * 1024' in store_header,
          'One-tap export requires bounded dedicated diagnostic store')
    check('AxsHomeBackdropGlassTestDiagnosticStore()' in aperture_package and
          'AxsHomeBackdropGlassTestDiagnosticLogKey()' in aperture_package and
          'AxsHomeBackdropGlassTestPackageDiagnosticAppend(message)' in aperture_package,
          'SpringBoard diagnostics must persist to exportable store')
    controller = source('Prefs/' + BUNDLE + '/' + NAME + 'RootListController.m')
    for token in ('axs_homeBackdropGlassTestExportApertureDiagnosticLog',
                  'AxsHomeBackdropGlassTestDiagnosticStore()',
                  'AxsHomeBackdropGlassTestDiagnosticLogKey()',
                  'UIActivityViewController', 'NSTemporaryDirectory()',
                  'AxsHomeBackdropGlassTestDiagnosticTextLimit'):
        check(token in controller, 'Missing one-tap diagnostic export contract: ' + token)
    for relative in ('Prefs/' + BUNDLE + '/Resources/Root.plist',
                     'Prefs/' + BUNDLE + '/Resources/' + NAME + 'Root.plist'):
        spec = plistlib.loads((ROOT / relative).read_bytes())
        buttons = [x for x in spec['items'] if x.get('cell') == 'PSButtonCell' and
                   x.get('action') == 'axs_homeBackdropGlassTestExportApertureDiagnosticLog']
        check(len(buttons) == 1, 'Settings page must expose the log export button')
    check('completionWithItemsHandler' in controller and 'removeItemAtURL:fileURL' in controller,
          'Temporary share file must be cleaned after export')
    for token in ('originalViewHidden','originalLayerHidden','appliedViewHidden',
                  'appliedLayerHidden','AxsHomeBackdropGlassTestApertureSetHidden(state, material)'):
        check(token in aperture, 'Aperture view/layer restoration contract missing: ' + token)
    check('AxsHomeBackdropGlassTestApertureApplySafe' in aperture and
          'AxsHomeBackdropGlassTestApertureReconciling = YES;' in aperture and
          'AxsHomeBackdropGlassTestApertureNeutralize' in aperture and
          'AxsHomeBackdropGlassTestApertureNeutralize(state, container)' in aperture and
          'AxsHomeBackdropGlassTestApertureNeutralize(state, host)' in aperture and
          'insertSubview:glass atIndex:glassIndex' in aperture and
          'NSUInteger glassIndex = (glow && glow.superview == host) ? 1U : 0U;' in aperture and
          'settings.enabled && settings.dynamicIslandEnabled' not in aperture.split(
              'static void AxsHomeBackdropGlassTestApertureInstallOnMain(void)')[1].split(
              'void AxsHomeBackdropGlassTestInstallApertureHooks')[0],
          'Aperture safe refresh, original 2e248 neutralization, and off-state later-install contract missing')
    aperture_neutralize=aperture.split('static BOOL AxsHomeBackdropGlassTestApertureNeutralize(',1)[1].split('// Exact role predicates',1)[0]
    aperture_restore=aperture.split('static BOOL AxsHomeBackdropGlassTestApertureRestoreOne(',1)[1].split('static BOOL AxsHomeBackdropGlassTestApertureRestoreChanges(',1)[0]
    check('if (opaque != change.appliedOpaque) change.originalOpaque = opaque;' in aperture_neutralize and
          'BOOL viewRewritten = !AxsHomeBackdropGlassTestApertureObjectValuesEqual(' in aperture_neutralize and
          'if (!change.filtersOwned || filters != nil) change.originalFilters = filters;' in aperture_neutralize and
          'if (!change.backgroundFiltersOwned || backgroundFilters != nil)' in aperture_neutralize and
          'change.filtersOwned = YES;' in aperture_neutralize and
          '@try { [layer setValue:nil forKey:@"filters"]; }' in aperture_neutralize and
          '@try { [layer setValue:nil forKey:@"backgroundFilters"]; }' in aperture_neutralize and
          'if (change.filtersOwned) @try {' in aperture_restore and
          'if (change.backgroundFiltersOwned) @try {' in aperture_restore and
          'CGColorRef original = layerColorOwned' in aperture_restore and
          'change.originalLayerBackgroundColor' in aperture_restore and
          '(layerColorBefore ? layerColorBefore.CGColor : NULL)' in aperture_restore and
          'return NO; // Real identity change still fails closed.' in aperture_neutralize,
          'Aperture neutralization must reapply per-property and preserve owned restoration')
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
          'BOOL transientNotificationMiss=' in native_overlay and
          'if (!transientNotificationMiss) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);' in native_overlay,
          'Established notification attachment must survive transient window/route misses only')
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
        dylib = unique('Library/MobileSubstrate/DynamicLibraries/' + NAME + '.dylib')
        dylib_raw = read(dylib)
        verify_macho(dylib_raw, NAME)
        check((NAME + 'NativeView').encode() in dylib_raw, 'Native view class absent in payload')
        check(b'AxsLiquidFactoryGlassView' not in dylib_raw, 'Legacy factory class in payload')
        injection = plistlib.loads(read(dylib[:-6] + '.plist'))
        check(injection == {'Filter': {'Bundles': ['com.apple.springboard']}}, 'Injection must be SpringBoard-only')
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
    from verify_aperture_stability import main as verify_aperture_stability
    verify_aperture_stability()
    if args.package:
        verify_package(args.package.resolve())


if __name__ == '__main__':
    main()
