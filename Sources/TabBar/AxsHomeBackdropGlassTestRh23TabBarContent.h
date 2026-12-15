#pragma once
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
@interface AxsHomeBackdropGlassTestRh23TabBarView : UIView
- (void)AxsHomeBackdropGlassTestRh23TabBarSetController:(UITabBarController *)controller;
- (nullable NSError *)AxsHomeBackdropGlassTestRh23TabBarRenderError;
- (void)AxsHomeBackdropGlassTestRh23TabBarSetContentControls:(NSArray<UIView *> *)controls;
- (void)AxsHomeBackdropGlassTestRh23TabBarSetPlatterFrame:(CGRect)frame;
- (void)AxsHomeBackdropGlassTestRh23TabBarSynchronize;
- (void)AxsHomeBackdropGlassTestRh23TabBarSetHighlightedIndex:(NSInteger)index anchor:(CGFloat)anchor dragging:(BOOL)dragging animated:(BOOL)animated;
- (void)AxsHomeBackdropGlassTestRh23TabBarSetTrackingLocation:(CGPoint)location initialLocation:(CGPoint)initialLocation;
- (void)AxsHomeBackdropGlassTestRh23TabBarResetHighlightAnimated:(BOOL)animated;
- (nullable UIView *)AxsHomeBackdropGlassTestRh23TabBarControlAtPoint:(CGPoint)point event:(nullable UIEvent *)event;
@end
FOUNDATION_EXPORT NSArray<UIView *> *AxsHomeBackdropGlassTestRh23TabBarCreateContentControls(UITabBarController *controller);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh23TabBarUpdateContentControls(NSArray<UIView *> *controls, UITabBarController *controller);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh23TabBarHandleTracking(UITabBar *bar, NSInteger state, CGPoint location);
FOUNDATION_EXPORT UIView * _Nullable AxsHomeBackdropGlassTestRh23TabBarPortForBar(UITabBar *bar);
FOUNDATION_EXPORT UITabBarController * _Nullable AxsHomeBackdropGlassTestRh23TabBarControllerForBar(UITabBar *bar);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh23TabBarActivateIndex(UITabBarController *controller, NSInteger index);
FOUNDATION_EXPORT NSDictionary<NSString *, id> *AxsHomeBackdropGlassTestRh23TabBarGeometry(CGRect bounds, NSArray<NSNumber *> *measuredWidths, BOOL compact, BOOL rightToLeft);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh23TabBarResetTracking(UITabBar *bar);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh23TabBarInstall(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh23TabBarUninstall(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh23TabBarReconcile(UITabBar * _Nullable bar);
NS_ASSUME_NONNULL_END
