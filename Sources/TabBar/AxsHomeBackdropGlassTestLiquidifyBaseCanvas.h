#pragma once
#import <MetalKit/MetalKit.h>
#import "AxsHomeBackdropGlassTestLiquidifyLegacyRecipePacker.h"
#import "AxsHomeBackdropGlassTestLiquidifyCaptureSurface.h"
NS_ASSUME_NONNULL_BEGIN
@interface AxsHomeBackdropGlassTestLiquidifyBaseCanvas : MTKView <MTKViewDelegate>
@property(nonatomic, strong, nullable) id<MTLTexture> AxsLiquidifySourceTexture;
@property(nonatomic, readonly, nullable) NSError *AxsLiquidifyRenderError;
/** GPU completion only; does not certify captured pixels or visual parity. Main thread. */
@property(nonatomic, readonly) BOOL AxsLiquidifyFrameReady;
@property(nonatomic, copy, nullable) void (^AxsLiquidifyFrameStateChanged)(BOOL ready, NSError * _Nullable error);
- (void)AxsLiquidifyInvalidateFrames;
/** Original tick/layout source: controller.selectedViewController.view; owner is weak. */
- (void)AxsLiquidifyBindTabBarController:(UITabBarController *)controller;
- (BOOL)AxsLiquidifyPrepareWithError:(NSError **)error;
- (void)AxsLiquidifySetRecipe:(NSDictionary *)recipe frame:(CGRect)frame;
- (void)AxsLiquidifySetCaptureSurface:(AxsHomeBackdropGlassTestLiquidifyCaptureSurface *)surface frame:(CGRect)frame;
/** Capture self.bounds after converting it into sourceView coordinates, as the original renderer does. */
- (BOOL)AxsLiquidifyCaptureSourceView:(UIView *)sourceView excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale glassFrame:(CGRect)glassFrame;
- (void)AxsLiquidifySetCaptureSourceView:(UIView *)sourceView excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale glassFrame:(CGRect)glassFrame;
- (BOOL)AxsLiquidifyCaptureView:(UIView *)view sourceRect:(CGRect)sourceRect excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale glassFrame:(CGRect)glassFrame;
@end
NS_ASSUME_NONNULL_END
