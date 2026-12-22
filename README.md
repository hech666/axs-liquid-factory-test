# 液态玻璃 — haoge

Current local candidate: `0.1.35+rh35-switch-fast-thumb-no-tabbar-widget-rwb-r6-quickactions-safe-tabbar4`, based on the verified r6 widget-background and Quick Actions baseline. The previous simplified capsule path is removed. This candidate embeds the standalone LiquidAss TabBar implementation as a separate `liquidassTabBar.dylib` target in the same DEB, with its working full renderer/interaction code retained and only the current plugin’s `enabled` plus `tabBarEnabled` switches bridged. Source contracts are pending final build; device behavior is unverified.

- Display name: 液态玻璃; master switch: 启用液态玻璃; author/maintainer: haoge.
- Tweak binaries and matching filters: `liquideffect.dylib/.plist`, `liquideffectUIKit.dylib/.plist`, and the verified upstream-derived `liquidassTabBar.dylib/.plist` as a separate target within this package.
- Icon is the exact user-provided PNG, copied without redraw or resampling.
- The removed app-navigation replacement has no source module, startup hook, settings entry, or dedicated shared-engine branch in this candidate.
- Switch white thumb now crossfades in as glass contracts, using complementary alpha instead of waiting until expansion falls below 0.01. The delivered test package's click size/hold/easing and drag behavior are retained, including 70×46 pt click target, 0.42-second hold, and 54×34 pt / 0.22-second drag release. Slider code and fixed control optics (5/4/0) are unchanged.
- Local source contracts and 24 Objective-C translation units passed strict `-Wall -Wextra -Werror` syntax checking. No cloud build, new DEB, installation or device validation has been performed for this candidate.

**LiquidAss TabBar attribution:** The integrated tab-bar hook and required shared glass sources are from LiquidAss 0.1.1-2b by winaviation-tweaks: https://github.com/winaviation-tweaks/liquidass, licensed CC BY-NC 4.0 (see `Sources/LiquidAssTabBar/LICENSE`). This adaptation is not endorsed by the original authors. The merged package conflicts with the separately packaged `com.axs.liquidass.tabbar` to prevent two copies of the same hooks from loading.

**RH35 LiquidAss attribution:** The interaction/motion adaptation is based on LiquidAss by winaviation-tweaks: https://github.com/winaviation-tweaks/liquidass, licensed CC BY-NC 4.0: https://creativecommons.org/licenses/by-nc/4.0/. RH35 adapted its dual-thumb and damped motion behavior to this plugin's UIKit hook/host bridge and RH15 CA glass renderer; this is not the original LiquidAss implementation and does not ship its binary or custom CAFilter. No endorsement is implied.

**The sections below are retained rh15 baseline implementation notes, not a complete RH23 route inventory.** The current Makefile and `ci/verify_package.py` are authoritative.

Private arm64e RootHide rh15 baseline, package version `0.1.15+rh15-notification`. It is based on the rh13 lifecycle source, retains rh13's other routes unchanged, and changes only notification host lifecycle handling plus package/version checks. The rh14 device test still failed; this candidate targets a newly identified original-code divergence and is not a claim of a proven device root cause. Dock, Quick, Search, widgets, folders and aperture implementations are not modified. No original plugin binary is built or shipped.

## Build boundary

The frozen rh15 SpringBoard target listed ten translation units: Hooks, Preferences, NativeOverlay, Aperture, AperturePackageLayers, Widget, Folder, NativeView, NativeConfiguration, and NativeMesh. RH22 adds Volume as its eleventh; its separate UIKit target has seven units. NativeMesh alone uses MRC (`-fno-objc-arc`); the others use ARC. The preference bundle has two source units. The build script defaults to RootHide and the cloud workflow passes `roothide` explicitly. Verify the effective Mesh compiler command in the cloud log: its per-file MRC flag must follow the target ARC flag. Linked public frameworks are UIKit, Foundation, CoreFoundation, CoreGraphics, CoreImage, and QuartzCore. The separate settings bundle additionally needs the private Preferences framework.

Native geometry/backdrop code lives under `Sources/Native/`. It uses capability-checked private CA classes and must leave native material intact if a required capability is absent. The intended replacement is inside the material host, below retained foreground content, not a sibling that hides the whole native host. Native state restoration and precise matching are owned by NativeOverlay.

## Hooks and lifecycle

The runtime table follows the original system-route registrations: standard and floating Dock `setBackgroundView:` / `layoutSubviews`; `MTMaterialView` color/traits/weight/blur/layout/window entries, with independent runtime argument ABI checks; notification short-look controller `viewDidAppear:` / `viewDidLayoutSubviews` and short-look view move/layout; and Quick button `layoutSubviews` only. There are no guessed Quick state/private-update hooks and no generic UIVisualEffectView hooks. Each method owns its saved IMP, inherited methods are materialized only on the target class, and the system method runs first.

Dock selects the first original direct material child, or the floating background's first depth-six material descendant. Search requires the exact material class and eight-ancestor accessory scope; notifications retain the original folder exclusions and NC ancestors. Quick re-reads its actual `_containerView` ivar and first depth-four effect descendant after each layout. If a layout momentarily finds no effect host, the previous Quick host is retained only while it remains attached to that same live container; a later original layout switches to a newly found host or the old host is restored when it leaves the container. For notifications, an already-established glass/journal is kept when the same MTMaterialView temporarily misses the notification route or window; the next matching material/root layout reuses it. Explicit notification disable, pending failed restoration, invalid geometry, oversize or a concrete different route still clean up. Preference changes reconcile existing Dock/Search attachments in place instead of pre-removing them, avoiding a pending-restore race; normal Dock/Search lifecycle callbacks remain unchanged. Initial/activation/preference discovery is bounded; no full-screen Home route or frame timer is added.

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

- Widget retains the SpringBoard controller/host route and adds a separate renderer route for `chronod` plus the Default/CarPlay WidgetRenderer processes. Based on the user's supplied RemoveWidgetBackground 2.1.1 source, the renderer uses its >150×150 `RBShape` order (iOS 15 all qualifying rects zero; iOS 16 first preserved then zero; iOS 17 first preserved, second zero, third preserved, then zero) and sets eligible iOS 17 `RBLayer`s non-opaque before display. It also keeps scoped UIView background clearing with original-color restoration. On the SpringBoard host side, persisted snapshot/background updates are suppressed only while the native glass route is actually ready, to avoid permanently blocking the system fallback. Static checks pass; device behavior remains unverified.
- Folder uses the recovered `MTMaterialView`, `SBFolderBackgroundView`, `SBFolderIconImageView`, and `SBFolderIconZoomAnimator` callbacks. Native material is suppressed only after the glass is ready and foreground checks pass; the original display-link corner driver is not included.
- Dynamic Island uses the recovered System Aperture controller/container/curtain lifecycle callbacks, exact object/ivar route reads, bounded descendant search, original 2e248 non-recursive transparency on the selected container and clipping host, UIView host insertion at index 0, and compare-before-restore journals. The separate CAPackage route also covers the recovered `Root Layer` / torch / baked / lens / body cleanup with reversible per-layer state and CoreImage mask handling. Gain-map layer-class replacement, transition-shadow, media/background and hide-island routes are intentionally omitted.

Most route code remains SpringBoard-only; the renderer module installs only in the target chronod/WidgetRenderer processes. All modules are namespaced and event-driven, with no timers or screenshot capture. Static contracts are not device proof.
