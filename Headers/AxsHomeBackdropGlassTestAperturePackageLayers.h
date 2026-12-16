#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/* Installs only the recovered CAPackage-view callbacks in SpringBoard. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallAperturePackageLayerHooks(void);
/* Diagnostic-only event trace and bounded view/layer scan from the live aperture tree. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestDiagnosticApertureRecord(NSString *message);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestDiagnosticApertureHookStatus(
    const char *className, const char *selectorName, BOOL installed);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestDiagnosticApertureEvent(
    id object, const char *className, const char *selectorName);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestDiagnosticScanApertureRoot(id root, const char *eventName);

/* Reconcile tracked package-layer mutations after preference/state changes. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshAperturePackageLayers(void);

NS_ASSUME_NONNULL_END
