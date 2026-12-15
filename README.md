# Home Backdrop Glass Test — rh23 Dynamic Island stability candidate

Private arm64e RootHide source candidate, package version `0.1.23+rh23-aperture-stability`. This isolated successor to rh21 (`ed9fbf634faca5bbb9545c848a34a8b99afdb5ef`) keeps the frozen rh15 notification base (`d6d4852691c402b54e2c23d36168e017f8a9c499`). Aperture alone selects ordinary host corner-radius animation copying and an owner-controlled visibility facade without transient NativeReady removal. Nested Aperture callbacks are coalesced in a finite follow-up pass. GainMap initialization uses a retained-return C IMP. Generic notification/Dock/Search/Quick/Folder/Widget paths and the CAPackage cleaner are unchanged; the new instance flag defaults to NO. This does not merge the other Volume/Keyboard/TabBar branch or rh16–rh20. The central physical camera cutout is not targeted. Static/cloud build acceptance is not device appearance proof; side-background ownership is still unobserved. No original plugin binary is built or shipped.

## Build boundary

The main Makefile explicitly lists eleven translation units: Hooks, Preferences, NativeOverlay, Aperture, ApertureGainMap, AperturePackageLayers, Widget, Folder, NativeView, NativeConfiguration, and NativeMesh. NativeMesh alone uses MRC (`-fno-objc-arc`); the others use ARC. The build script defaults to RootHide and the cloud workflow passes `roothide` explicitly. Verify the effective Mesh compiler command in the cloud log: its per-file MRC flag must follow the target ARC flag. Linked public frameworks are UIKit, Foundation, CoreFoundation, CoreGraphics, CoreImage, and QuartzCore. The separate settings bundle additionally needs the private Preferences framework.

Native geometry/backdrop code lives under `Sources/Native/`. It uses capability-checked private CA classes and must leave native material intact if a required capability is absent. The intended replacement is inside the material host, below retained foreground content, not a sibling that hides the whole native host. Native state restoration and precise matching are owned by NativeOverlay.

## Hooks and lifecycle

The runtime table follows the original system-route registrations: standard and floating Dock `setBackgroundView:` / `layoutSubviews`; `MTMaterialView` color/traits/weight/blur/layout/window entries, with independent runtime argument ABI checks; notification short-look controller `viewDidAppear:` / `viewDidLayoutSubviews` and short-look view move/layout; and Quick button `layoutSubviews` only. There are no guessed Quick state/private-update hooks and no generic UIVisualEffectView hooks. Each method owns its saved IMP, inherited methods are materialized only on the target class, and the system method runs first.

Dock selects the first original direct material child, or the floating background's first depth-six material descendant. Search requires the exact material class and eight-ancestor accessory scope; notifications retain the original folder exclusions and NC ancestors. Quick re-reads its actual `_containerView` ivar and first depth-four effect descendant after each layout. If a layout momentarily finds no effect host, the previous Quick host is retained only while it remains attached to that same live container; a later original layout switches to a newly found host or the old host is restored when it leaves the container. For notifications, an already-established glass/journal is kept when the same MTMaterialView temporarily misses the notification route or window; the next matching material/root layout reuses it. Explicit notification disable, pending failed restoration, invalid geometry, oversize or a concrete different route still clean up. Quick/Search/Dock lifecycle rules are unchanged. Initial/activation/preference discovery is bounded; no full-screen Home route or frame timer is added.

The recovered `a9bc/b040` order is applied inside that exact host: view/layer color, material effect/filter suppression, depth-six view traversal and depth-four layer traversal. ContentView is not categorically rejected. Foreground text, images, controls and their ancestors are never hidden. Background setters may rebuild the native subtree, so children are re-read afterwards; the glass layer is reattached at index zero in the same event. Repeated writes retain a paired color journal and execute the latest requested value, without first restoring and recreating a stable native effect every layout. Disable/offwindow/route replacement restores only values still equal to the tweak's writes. Optional unavailable KVC setters are skipped per key; read/write failures retain rollback state instead of discarding its baseline.

Notification stack dimming is an auxiliary path, not a glass host. rh13 follows the recovered Liquidify 0xbb78/0xbf18/0xbcec sequence: resolve one preview's `backgroundMaterialView` first, then a depth-six `MTMaterialView` fallback; require that selected material's glass to be ready; copy its corner radius/masked corners/curve to the dimming view; and journal `UIView.hidden`, `UIView.alpha`, and `layer.opacity` compare-before-write. It does not impose rh11's all-card NativeReady gate, so an unrelated card rebuilding cannot restore the entire stack overlay. A partial hide/rollback failure keeps the short-look root eligible for the bounded activation refresh; a fully restored or no-longer-eligible root leaves that retry set. Repeated layout performs no captures or frame timers.

Installation attempts happen only on launch, activation and real bundle-load events (maximum ten). Each activation also performs a bounded current-host refresh; it is supplementary to original layout callbacks. Private APIs, reversible-journal assumptions and the foreground safety adaptation remain device-test requirements, not proven equivalence to the original binary.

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

## Original extra routes in rh11

The new default-off controls are `widgetEnabled`, `folderEnabled`, and `dynamicIslandEnabled`.

- Widget uses the recovered SpringBoard controller routes (`CHUISAvocadoHostViewController`, `CHUISWidgetHostViewController`, `SBHWidgetViewController`, `SBHWidgetStackViewController`, `WGWidgetListItemViewController`) and attaches a namespaced glass view to the controller root below retained content. WidgetRenderer/chronod, RBShape, snapshot, color-scheme and icon-label routes are intentionally not included in this candidate.
- Folder uses the recovered `MTMaterialView`, `SBFolderBackgroundView`, `SBFolderIconImageView`, and `SBFolderIconZoomAnimator` callbacks. Native material is suppressed only after the glass is ready and foreground checks pass; the original display-link corner driver is not included.
- Dynamic Island retains rh15's recovered System Aperture lifecycle, reversible clipping-host journals, and CAPackage layer cleanup. This candidate additionally restores the omitted original `_SBGainMapView` `initWithFrame:` / `layoutSubviews` / class `layerClass` hooks and `SAUILayoutSpecifyingElementViewController` transition-shadow hooks, gated by the master and Dynamic Island settings. The broader original media/background and hide-island routes remain out of scope.

All new modules are SpringBoard-only, namespaced, bounded, and event-driven; they do not use timers or screenshot capture. Static contracts are not compile, load, visual, performance, or device proof.
