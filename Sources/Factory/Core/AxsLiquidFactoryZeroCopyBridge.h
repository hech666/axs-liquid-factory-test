// AxsLiquidFactoryZeroCopyBridge from AxsLiquidFactory 1.4.0 arm64e. Original ABI and ivar order.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreVideo/CoreVideo.h>
#import <Metal/Metal.h>

NS_ASSUME_NONNULL_BEGIN
@interface AxsLiquidFactoryZeroCopyBridge : NSObject {
    id<MTLDevice> _Nullable _device;
    CVMetalTextureCacheRef _Nullable _textureCache;
    CVPixelBufferRef _Nullable _pixelBuffer;
    CVMetalTextureRef _Nullable _cvTexture;
}
- (nullable instancetype)initWithDevice:(id<MTLDevice>)device;
@property(nonatomic, readonly, getter=hasTextureCache) BOOL hasTextureCache;
- (BOOL)setupBufferWithWidth:(NSInteger)width height:(NSInteger)height;
- (nullable id<MTLTexture>)renderWithActions:(nullable void (^)(CGContextRef context))actions;
@end
NS_ASSUME_NONNULL_END
