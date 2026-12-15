#pragma once
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Minimal App UITabBar adapter for the RH15 UIKit-native live glass factory.
 * Call Install from the app/UIKit bootstrap on the main thread. The module is
 * preference-gated by the shared `enabled` + `tabBarEnabled` preferences.
 */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15TabBarInstall(void);
/** Restore every touched _UIBarBackground and detach module overlays. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15TabBarUninstall(void);
/** Reconcile one bar, or pass nil to reconcile all bars seen by the hook. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15TabBarReconcile(UITabBar * _Nullable bar);
/** Main-thread diagnostic snapshot; it does not change host UI. */
FOUNDATION_EXPORT NSDictionary<NSString *, id> *AxsHomeBackdropGlassTestRh15TabBarStatus(void);

NS_ASSUME_NONNULL_END
