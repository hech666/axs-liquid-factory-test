// AxsLiquidFactoryGlassView recovered from LiquidGlassKeyboard.dylib class metadata.
#import <UIKit/UIKit.h>
#import <MetalKit/MetalKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <simd/simd.h>
#import <Metal/Metal.h>
#import <dispatch/dispatch.h>
#import "AxsLiquidFactoryTypes.h"
#include <stdbool.h>

@class AxsLiquidFactoryZeroCopyBridge, AxsLiquidFactoryShadowView, AxsLiquidFactoryBackdropView;


NS_ASSUME_NONNULL_BEGIN

__attribute__((visibility("hidden")))
@interface AxsLiquidFactoryGlassView : MTKView {
@private
    AxsLiquidFactoryConfiguration _glass;
    id<MTLCommandQueue> _Nullable _commandQueue;
    id<MTLBuffer> _Nullable _uniformsBuffer;
    AxsLiquidFactoryZeroCopyBridge * _Nullable _zeroCopyBridge;
    id<MTLTexture> _Nullable _backgroundTexture;
    __weak AxsLiquidFactoryShadowView * _Nullable _shadowView;
    AxsLiquidFactoryBackdropView * _Nullable _backdropView;
    dispatch_semaphore_t _Nullable _axsFramePermit;
    NSInteger _axsCaptureWidth;
    NSInteger _axsCaptureHeight;
    CFTimeInterval _axsLastCaptureTime;
    NSTimeInterval _captureInterval;
    BOOL _axsCaptureRequested;
    BOOL _axsReady;
    BOOL _axsNeedsBlur;
    NSUInteger _axsRenderGeneration;
    id<MTLTexture> _Nullable _axsFilteredTexture;
    bool _autoCapture;
    bool _prefersRootViewCapture;
    bool _prefersClippedBackdropCapture;
    bool _prefersBackdropOnlyCapture;
    bool _boostsCoverSheetThumbVisibility;
}
@property(nonatomic) bool autoCapture;
/* Sampling happens only after buffer setup inside the nonblocking frame slot. */
@property(nonatomic) NSTimeInterval captureInterval;
@property(nonatomic, copy, nullable) void (^renderStateHandler)(BOOL ready);
@property(nonatomic, weak, nullable) UIView *captureExclusionView;
- (void)requestBackgroundCapture;
@property(nonatomic) bool prefersRootViewCapture;
@property(nonatomic) bool prefersClippedBackdropCapture;
@property(nonatomic) bool prefersBackdropOnlyCapture;
@property(nonatomic) bool boostsCoverSheetThumbVisibility;
+ (nullable instancetype)thumbViewWithMagnification:(CGFloat)magnification;
+ (nullable instancetype)lensView;
+ (nullable instancetype)regularView;
- (nullable instancetype)initWithLiquidGlass:(AxsLiquidFactoryConfiguration)configuration;
- (void)setupMetal;
- (void)axs_liquidfactory_removeBackdropView;
- (void)captureBackground;
- (void)captureRootView;
- (void)captureBackdrop;
- (void)blurTexture;
- (void)updateUniforms;
@end

NS_ASSUME_NONNULL_END
_Static_assert(sizeof(AxsLiquidFactoryShaderUniforms) == 384, "Metal uniform ABI");
_Static_assert(sizeof(AxsLiquidFactoryConfiguration) == 448, "objc method argument ABI");
