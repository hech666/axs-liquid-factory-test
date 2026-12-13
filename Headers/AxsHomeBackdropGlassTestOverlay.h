#import <UIKit/UIKit.h>
#import "AxsLiquidFactory.h"

NS_ASSUME_NONNULL_BEGIN

/* Dock material route only. Home full-screen overlay is intentionally disabled. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *materialView);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *materialView);
FOUNDATION_EXPORT NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class dockClass);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshAllHosts(void);

NS_ASSUME_NONNULL_END
