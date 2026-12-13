# Home Backdrop Glass Test — rh8 native CA backend

Private arm64e RootHide test tweak, package version `0.1.8+rh8`. Only SpringBoard is injected. No full-screen Home overlay, legacy screenshot factory, Metal render loop, or bundled original plugin binary is part of the tweak build.

## Build boundary

The main Makefile explicitly lists six translation units: Hooks, Preferences, NativeOverlay, NativeView, NativeConfiguration, and NativeMesh. NativeMesh alone uses MRC (`-fno-objc-arc`); the others use ARC. Verify the effective Mesh compiler command in the cloud log: its per-file MRC flag must follow the target ARC flag. Linked public frameworks are only UIKit, Foundation, CoreFoundation, CoreGraphics, and QuartzCore. The separate settings bundle additionally needs the private Preferences framework.

Native geometry/backdrop code lives under `Sources/Native/`. It uses capability-checked private CA classes and must leave native material intact if a required capability is absent. The intended replacement is inside the material host, below retained foreground content, not a sibling that hides the whole native host. Native state restoration and precise matching are owned by NativeOverlay.

## Hooks and lifecycle

Exact `MTMaterialView` and `UIVisualEffectView` instances reconcile after their original `layoutSubviews`, `didMoveToWindow`, `didMoveToSuperview`, and `traitCollectionDidChange:` implementations. Every class/method pair has an independent saved IMP. Inherited methods are materialized on the target class, never replaced on all UIView instances.

Known roots (`SBDockView`, `SBFloatingDockPlatterView`, `CSQuickActionsButton`, `NCNotificationShortLookView`, `NCNotificationListView`, `SBFolderScrollAccessoryView`) run a maximum-96-node subtree reconciliation after original layout. Root discovery is not permission to replace an unknown descendant: NativeOverlay must still validate it. Installation is retried only on launch, application activation, and bundle-load events, up to ten actual install passes. There is no retry timer or per-frame scan. Initial existing-host discovery occurs once when a window exists; settings-triggered refresh is a separate explicit operation.

## Settings and compatibility

Storage remains normalized 0–1 in `com.axs.home-backdrop-glass-test`:

| Stored key | Display | Mapping | Default |
|---|---|---|---|
| `refractionThickness` | 折射边缘宽度 | `1 + 22*x` (1–23) | 12 |
| `dispersion` | 折射强度, not chromatic dispersion | `40*x` (0–40) | 20 |
| `blur` | 模糊 | `12*x` (0–12) | 6 |

The existing `dispersion` key is intentionally retained; it now means refraction strength. The backend may adapt blur for iOS 17+ (the intended platform-adjusted default is 2); the preference display is the nominal 0–12 control, not a promise of an identical private-filter radius on every OS. `Root.plist` and `AxsHomeBackdropGlassTestRoot.plist` are identical and use the same custom slider with mapped numeric/accessibility values.

Master `enabled` retains default on. Independent `dockEnabled`, `quickActionsEnabled`, `notificationEnabled`, and `searchPillEnabled` remain default off. Existing stored choices are not overwritten. Disabled/offwindow/reused/unsupported hosts must restore owned native state; changes made by the system or another tweak must not be blindly overwritten.

## Validation, not a visual PASS

Run `python3 ci/verify_package.py --source-only` for source/plist contracts, then `python3 ci/verify_package.py path/to/package.deb` after a cloud build. The latter checks control metadata, safe payload paths, arm64e Mach-O payloads, injection filter, native class evidence, preference resources, and PreferenceLoader entry. It only inspects/extracts the package; it does **not** install it or prove signature trust, loadability, appearance, or animation quality.

The integration work itself does not build iOS binaries, push, download a package, install, or respring. Cloud compilation and on-device validation remain required: Dock transition, Quick glyph/press state, notification/banner reuse, Search pill, native visibility restoration, settings toggles, traits, offwindow teardown, conflicts, and private-CA availability. Do not report a screenshot or runtime PASS without actual device evidence.
