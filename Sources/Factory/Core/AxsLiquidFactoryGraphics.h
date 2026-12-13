// Static reconstruction of AxsLiquidFactory 1.4.0 arm64e keyboard graphics classes.
// Original class names retained. No original binary is loaded or linked.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <Metal/Metal.h>

NS_ASSUME_NONNULL_BEGIN
@interface AxsLiquidFactoryBackdropView : UIView
@end

@interface AxsLiquidFactoryShadowView : UIView
@end

@interface AxsLiquidFactoryRenderer : NSObject {
    id<MTLDevice> _device;
    id<MTLRenderPipelineState> _pipelineState;
}
+ (nullable instancetype)shared;
@property(nonatomic, readonly, nullable) id<MTLDevice> device;
@property(nonatomic, readonly, nullable) id<MTLRenderPipelineState> pipelineState;
@end
NS_ASSUME_NONNULL_END
