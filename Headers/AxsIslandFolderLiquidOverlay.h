#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/* Native live-material routes; Home full-screen overlay is intentionally absent. */
FOUNDATION_EXPORT void AxsIslandFolderLiquidReconcileDockMaterial(UIView *materialView);
FOUNDATION_EXPORT void AxsIslandFolderLiquidRemoveDockMaterialOverlay(UIView *materialView);
/* Preserve a known-good notification attachment across transient route/window misses. */
FOUNDATION_EXPORT BOOL AxsIslandFolderLiquidCanRetainNotificationMaterial(UIView *materialView);
FOUNDATION_EXPORT NSUInteger AxsIslandFolderLiquidScanDockMaterials(Class dockClass);
FOUNDATION_EXPORT void AxsIslandFolderLiquidRefreshAllHosts(void);
FOUNDATION_EXPORT void AxsIslandFolderLiquidReconcileSubtree(UIView *root, NSUInteger budget);
/* Original bf18/c098 notification dimming helper; never the glass host. */
FOUNDATION_EXPORT BOOL AxsIslandFolderLiquidNativeTransactionActive(void);
FOUNDATION_EXPORT void AxsIslandFolderLiquidReconcileNotificationRoot(UIView *root);

NS_ASSUME_NONNULL_END
