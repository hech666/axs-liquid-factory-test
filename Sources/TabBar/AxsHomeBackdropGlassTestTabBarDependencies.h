#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
/* Independent-plugin boundary: never call original Liquidify authorization,
 * load its dylib, or synthesize success. Renderer readiness is reported by
 * the real namespaced view's RenderError result. */
@interface AxsHomeBackdropGlassTestTabBarView : UIView
- (void)AxsHomeBackdropGlassTestTabBarSetController:(UITabBarController *)controller;
- (nullable id)AxsHomeBackdropGlassTestTabBarRenderError;
- (void)AxsHomeBackdropGlassTestTabBarSynchronize;
/* Renderer owner attaches these controls above its glass/pocket composition. */
- (void)AxsHomeBackdropGlassTestTabBarSetContentControls:(NSArray<UIView *> *)controls;
- (void)AxsHomeBackdropGlassTestTabBarSetPlatterFrame:(CGRect)frame;
- (void)AxsHomeBackdropGlassTestTabBarSetHighlightedIndex:(NSInteger)index anchor:(CGFloat)anchor dragging:(BOOL)dragging animated:(BOOL)animated;
/* Touch and initial points are in UITabBar/port bounds coordinates. Called
 * after SetHighlightedIndex; supplies continuous lens movement between items. */
- (void)AxsHomeBackdropGlassTestTabBarSetTrackingLocation:(CGPoint)location initialLocation:(CGPoint)initialLocation;
- (void)AxsHomeBackdropGlassTestTabBarResetHighlightAnimated:(BOOL)animated;
@end
FOUNDATION_EXPORT NSArray<UIView *> *AxsHomeBackdropGlassTestTabBarCreateContentControls(UITabBarController *controller);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestTabBarUpdateContentControls(NSArray<UIView *> *controls,UITabBarController *controller);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestTabBarHandleTracking(UITabBar *bar,NSInteger state,CGPoint location);
FOUNDATION_EXPORT UIView * _Nullable AxsHomeBackdropGlassTestTabBarPortForBar(UITabBar *bar);
FOUNDATION_EXPORT UITabBarController * _Nullable AxsHomeBackdropGlassTestTabBarControllerForBar(UITabBar *bar);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestTabBarActivateIndex(UITabBarController *controller,NSInteger index);
/* Independent adaptive placement helper used by the control foreground. It
 * preserves the source's 2-5 item limit, measured intrinsic widths, compact
 * breakpoints and RTL order, but is not a verbatim port of 0x3a934 geometry.
 * Keys: platter (NSValue CGRect), buttons (NSArray<NSValue CGRect>). */
FOUNDATION_EXPORT NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestTabBarGeometry(CGRect bounds,NSArray<NSNumber *> *measuredWidths,BOOL compact,BOOL rightToLeft);
NS_ASSUME_NONNULL_END
