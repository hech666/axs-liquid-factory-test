#pragma once
#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <CoreVideo/CoreVideo.h>
NS_ASSUME_NONNULL_BEGIN
/** IOSurface-backed BGRA capture compatible with a Metal texture cache. */
@interface AxsHomeBackdropGlassTestLiquidifyCaptureSurface : NSObject
@property(nonatomic,readonly) size_t width;
@property(nonatomic,readonly) size_t height;
@property(nonatomic,readonly) size_t bytesPerRow;
@property(nonatomic,readonly,nullable) id<MTLTexture> texture;
- (nullable instancetype)initWithDevice:(id<MTLDevice>)device width:(size_t)width height:(size_t)height;
- (nullable CGContextRef)beginWrite;
- (void)endWrite;
- (BOOL)isGPUIdle;
- (void)retainGPURead;
- (void)releaseGPURead;
/**
 * Render the source view's backing layer into this surface.
 * sourceRect is expressed in sourceView.bounds coordinates, matching the
 * original renderer's convertRect:toView: + CALayer renderInContext path.
 */
- (BOOL)captureView:(UIView *)view sourceRect:(CGRect)sourceRect excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale;
@end
NS_ASSUME_NONNULL_END
