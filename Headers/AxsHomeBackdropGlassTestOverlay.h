#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/* Dedicated synchronous entry, called only after the parent's two independent
 * original IMP wrappers. Search remains outside generic scan/reconcile/restore. */
FOUNDATION_EXPORT BOOL AxsHomeBackdropGlassTestSearchMatches(UIView *materialView);
FOUNDATION_EXPORT BOOL AxsHomeBackdropGlassTestSearchOwns(UIView *materialView);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestProcessOriginalSearchMaterial(UIView *materialView);

/* Native live-material routes; Home full-screen overlay is intentionally absent. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *materialView);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *materialView);
/* Preserve a known-good notification attachment across transient route/window misses. */
FOUNDATION_EXPORT BOOL AxsHomeBackdropGlassTestCanRetainNotificationMaterial(UIView *materialView);
FOUNDATION_EXPORT NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class dockClass);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshAllHosts(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestReconcileSubtree(UIView *root, NSUInteger budget);
/* Original bf18/c098 notification dimming helper; never the glass host. */
FOUNDATION_EXPORT BOOL AxsHomeBackdropGlassTestNativeTransactionActive(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestReconcileNotificationRoot(UIView *root);

NS_ASSUME_NONNULL_END
