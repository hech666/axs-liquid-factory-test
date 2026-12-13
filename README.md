# Axs Liquid Factory Test (Roothide)

Private test project for an arm64e RootHide tweak that replaces Dock `MTMaterialView` surfaces with the standalone liquid-glass factory. The Home full-screen backdrop is intentionally not overlaid.

## Settings

- `enabled`: master switch (default on)
- `refractionThickness`: 0–1 normalized control
- `dispersion`: 0–1 normalized control
- `blur`: 0–1 normalized control
- `dockEnabled`: Dock-only switch (default off)

The three material controls are independent and map to glass thickness, chromatic dispersion, and background blur. Dock matching is limited to exact `MTMaterialView` instances whose ancestor chain contains `SBDockView` or `SBFloatingDockPlatterView`; the overlay is inserted above the matched material sibling and the original material is hidden/restored.

## GitHub cloud build

Run **Actions → Roothide arm64e build → Run workflow**. A push to `main` also builds. The workflow follows the existing `LiquidAssClockRecovery` setup: clone `roothide/theos` with submodules, fetch `iPhoneOS16.5.sdk`, set `THEOS_PACKAGE_SCHEME=roothide`, build the tweak and PreferenceBundle, validate the package payload, and upload the `.deb` as a 30-day Actions artifact.

This workflow compiles/packages; it does not install or test on a device. Validate Dock appearance and the three sliders on-device before treating it as a release.
