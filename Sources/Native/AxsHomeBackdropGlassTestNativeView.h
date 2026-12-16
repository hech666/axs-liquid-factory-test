// Isolated live CA factory; recovered rendering, not original author source.
#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
NS_ASSUME_NONNULL_BEGIN
__attribute__((visibility("hidden")))
@interface AxsHomeBackdropGlassTestNativeView : UIView
// initWithFrame: follows UIView's nonnull initializer contract; the namespaced factory
// reports capability failure with nil and remains main-thread-only.
+ (nullable instancetype)axs_homeBackdropCreateWithFrame:(CGRect)frame;
// Search-only factory: original lifecycle is selected before any renderer setup.
// Required CA classes and backdrop allocation remain mandatory.
+ (nullable instancetype)axs_homeBackdropCreateSearchWithFrame:(CGRect)frame;
// Widget-only factory: preserve attachment across transient readiness loss.
+ (nullable instancetype)axs_homeBackdropCreateWidgetWithFrame:(CGRect)frame;
- (instancetype)initWithFrame:(CGRect)frame;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
// Always source:nil, main scope. Call after every bounds/radius/corners/trait change.
- (void)axs_homeBackdropUpdateForHost:(UIView *)host style:(NSInteger)style;
// Reports factory-selected lifecycle; never promotes an ordinary renderer.
// Search wrappers execute synchronously in UIKit's lifecycle without readiness gating.
- (BOOL)axs_homeBackdropUseOriginalSearchLifecycle;
- (void)axs_homeBackdropUpdateOriginalSearchForHost:(UIView *)host style:(NSInteger)style;
// Widget-specific full update without a whole-root layer.hidden/readiness gate.
- (BOOL)axs_homeBackdropUseOriginalWidgetLifecycle;
- (BOOL)axs_homeBackdropUpdateOriginalWidgetForHost:(UIView *)host style:(NSInteger)style;
// Structural check of the live backdrop/filter/mesh state, independent of the cached flag.
// This is not proof of pixels, compositing, or visual correctness.
- (BOOL)axs_homeBackdropRendererStructurallyValid;
// Strict attachment/configuration contract; not pixels or first-frame proof.
- (BOOL)axs_homeBackdropNativeReady;
// Explicit single retry for non-Dock route owners; ordinary updates are unchanged.
- (BOOL)axs_homeBackdropRebuildForHost:(UIView *)host style:(NSInteger)style;
@property (nonatomic, strong, nullable) NSNumber *blurRadiusOverride;
@property (nonatomic, strong, nullable) NSNumber *refractionStrengthOverride;
@property (nonatomic, strong, nullable) NSNumber *refractionHeightOverride;
@property (nonatomic, strong, nullable) UIColor *glassFillColorOverride;
@property (nonatomic, copy, nullable) NSArray<NSNumber *> *backdropColorMatrixOverride;
// Per-instance numbers only; no preference reader or notifications. Unknown keys ignored.
// blurRadius, refractionStrength, refractionEdgeDistance,
// refractionOuterEdgeDistance, meshCornerResolution. nil => recovered defaults.
@property (nonatomic, copy, nullable) NSDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestNative_configurationNumbers;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestNative_glassShellEnabled;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestNative_directionalBorderEnabled;
@end
NS_ASSUME_NONNULL_END
