#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/* Native live-material routes; Home full-screen overlay is intentionally absent. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *materialView);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *materialView);
FOUNDATION_EXPORT NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class dockClass);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshAllHosts(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestReconcileSubtree(UIView *root, NSUInteger budget);

NS_ASSUME_NONNULL_END
