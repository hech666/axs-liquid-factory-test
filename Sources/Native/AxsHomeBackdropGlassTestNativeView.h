// Isolated live CA factory; recovered rendering, not original author source.
#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
NS_ASSUME_NONNULL_BEGIN
__attribute__((visibility("hidden")))
@interface AxsHomeBackdropGlassTestNativeView : UIView
// initWithFrame: is main-thread-only; nil means structural runtime probe failed.
- (nullable instancetype)initWithFrame:(CGRect)frame;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
// Always source:nil, main scope. Call after every bounds/radius/corners/trait change.
- (void)axs_homeBackdropUpdateForHost:(UIView *)host style:(NSInteger)style;
// Structural attachment/readback only. NOT pixels, first-frame or compositing proof.
- (BOOL)axs_homeBackdropNativeReady;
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
