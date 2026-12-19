#import "AxsHomeBackdropGlassTestLiquidifyBaseCanvas.h"
#import "AxsHomeBackdropGlassTestLiquidifyMetalLibrary.h"
#import "AxsHomeBackdropGlassTestLiquidifyFrameGate.h"
#import <UIKit/UIKit.h>
#include <math.h>

@interface AxsHomeBackdropGlassTestLiquidifyBaseCanvas () {
    AxsLiquidifyFrameGate _AxsLiquidifyGate;
}
@property(nonatomic) CGSize AxsLiquidifyEpochSize;
@property(nonatomic) CGRect AxsLiquidifyEpochBounds;
@property(nonatomic) CGRect AxsLiquidifyEpochGlassFrame;
@property(nonatomic) CGRect AxsLiquidifyEpochSourceRect;
@property(nonatomic) CGFloat AxsLiquidifyEpochScale;
@property(nonatomic) BOOL AxsLiquidifyCaptureConfigured;
@property(nonatomic,strong) id<MTLCommandQueue> AxsLiquidifyQueue;
@property(nonatomic,strong) id<MTLRenderPipelineState> AxsLiquidifyPipeline;
@property(nonatomic,strong) AxsHomeBackdropGlassTestLiquidifyCaptureSurface *AxsLiquidifyCaptureSurface;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestLiquidifyCaptureSurface *> *AxsLiquidifyCaptureRing;
@property(nonatomic) NSUInteger AxsLiquidifyCaptureRingCursor;
@property(nonatomic,strong) NSDictionary *AxsLiquidifyRecipe;
@property(nonatomic,weak) UIView *AxsLiquidifyCaptureSource;
@property(nonatomic,weak) UITabBarController *AxsLiquidifySourceController;
// Exclusions can contain the owning port; retain them weakly to avoid a view cycle.
@property(nonatomic,strong) NSHashTable<UIView *> *AxsLiquidifyCaptureExclusions;
@property(nonatomic) CGFloat AxsLiquidifyCaptureScale;
@property(nonatomic) CGRect AxsLiquidifyGlassFrame;
@property(nonatomic) NSError *AxsLiquidifyStoredError;
@end

@implementation AxsHomeBackdropGlassTestLiquidifyBaseCanvas
- (instancetype)initWithFrame:(CGRect)frame device:(id<MTLDevice>)device {
    if ((self=[super initWithFrame:frame device:device])) {
        self.delegate=self;
        self.colorPixelFormat=MTLPixelFormatBGRA8Unorm;
        self.sampleCount=1;
        self.framebufferOnly=YES;
        self.enableSetNeedsDisplay=NO;
        self.paused=NO;
        self.clearColor=MTLClearColorMake(0,0,0,0);
        self.backgroundColor=UIColor.clearColor;
        self.opaque=NO;
        self.AxsLiquidifyCaptureRing=[NSMutableArray arrayWithCapacity:3];
        self.AxsLiquidifyQueue=[device newCommandQueue];
    }
    return self;
}
- (void)AxsLiquidifyBindTabBarController:(UITabBarController *)controller {
    if(!NSThread.isMainThread || self.AxsLiquidifySourceController==controller)return;
    self.AxsLiquidifySourceController=controller;
    [self AxsLiquidifyInvalidateFrames];
}
- (UIView *)AxsLiquidifyResolvedSourceView {
    UITabBarController *controller=self.AxsLiquidifySourceController;
    if(controller){
        // 0x38dc0..0x38de8 and 0x3b7cc..0x3b7f4 both use exactly this chain.
        return controller.selectedViewController.view;
    }
    return self.AxsLiquidifyCaptureSource;
}
- (NSError *)AxsLiquidifyRenderError { return self.AxsLiquidifyStoredError; }
- (BOOL)AxsLiquidifyFrameReady {
    if(!NSThread.isMainThread)return NO;
    UIView *source=self.AxsLiquidifyCaptureSource;
    CGRect sourceRect=(source && self.window && source.window==self.window) ?
        [self convertRect:self.bounds toView:source] : CGRectNull;
    return source && source==[self AxsLiquidifyResolvedSourceView] &&
        CGRectEqualToRect(sourceRect,self.AxsLiquidifyEpochSourceRect) &&
        _AxsLiquidifyGate.ready && !_AxsLiquidifyGate.failed && self.window &&
        CGSizeEqualToSize(self.AxsLiquidifyEpochSize,self.drawableSize) &&
        CGRectEqualToRect(self.AxsLiquidifyEpochBounds,self.bounds) &&
        CGRectEqualToRect(self.AxsLiquidifyEpochGlassFrame,self.AxsLiquidifyGlassFrame);
}
- (void)AxsLiquidifyNotifyFrameState {
    if(self.AxsLiquidifyFrameStateChanged)
        self.AxsLiquidifyFrameStateChanged(self.AxsLiquidifyFrameReady,self.AxsLiquidifyStoredError);
}
- (void)AxsLiquidifyInvalidateFrames {
    if(!NSThread.isMainThread)return;
    AxsLiquidifyFrameGateReset(&_AxsLiquidifyGate);
    self.AxsLiquidifyEpochSize=self.drawableSize;
    self.AxsLiquidifyEpochBounds=self.bounds;
    self.AxsLiquidifyEpochGlassFrame=self.AxsLiquidifyGlassFrame;
    self.AxsLiquidifyEpochScale=self.AxsLiquidifyCaptureScale;
    UIView *source=self.AxsLiquidifyCaptureSource;
    self.AxsLiquidifyEpochSourceRect=(source && self.window && source.window==self.window) ?
        [self convertRect:self.bounds toView:source] : CGRectNull;
    self.AxsLiquidifyStoredError=nil;
    [self AxsLiquidifyNotifyFrameState];
}
- (void)AxsLiquidifyFailFrame:(NSError *)error {
    AxsLiquidifyFrameGateFail(&_AxsLiquidifyGate);
    self.AxsLiquidifyStoredError=error;
    [self AxsLiquidifyNotifyFrameState];
}
- (NSError *)AxsLiquidifyFrameError:(NSInteger)code reason:(NSString *)reason {
    return [NSError errorWithDomain:@"com.axs.liquidify.base-canvas" code:code
                          userInfo:@{NSLocalizedDescriptionKey:reason}];
}
- (BOOL)AxsLiquidifyPrepareWithError:(NSError **)error {
    if(error)*error=nil;
    if(!NSThread.isMainThread)return NO;
    if(!self.device||!self.AxsLiquidifyQueue){
        self.AxsLiquidifyStoredError=[NSError errorWithDomain:@"com.axs.liquidify.base-canvas" code:1 userInfo:@{NSLocalizedDescriptionKey:@"Metal device or queue unavailable"}];
        if(error)*error=self.AxsLiquidifyStoredError;return NO;
    }
    NSError *e=nil;
    self.AxsLiquidifyPipeline=[AxsHomeBackdropGlassTestLiquidifyMetalLibrary baseBackgroundPipelineWithDevice:self.device pixelFormat:self.colorPixelFormat error:&e];
    if(!self.AxsLiquidifyPipeline){
        self.AxsLiquidifyStoredError=e?:[NSError errorWithDomain:@"com.axs.liquidify.base-canvas" code:2 userInfo:@{NSLocalizedDescriptionKey:@"Original base pipeline is not ready"}];
        if(error)*error=self.AxsLiquidifyStoredError;return NO;
    }
    NSBundle *bundle=[AxsHomeBackdropGlassTestLiquidifyMetalLibrary resourceBundle];
    NSDictionary *recipe=AxsHomeBackdropGlassTestLiquidifyLegacyBaseRecipe(bundle,&e);
    if(!recipe){self.AxsLiquidifyStoredError=e; if(error)*error=e;return NO;}
    self.AxsLiquidifyRecipe=recipe;
    [self AxsLiquidifyInvalidateFrames];
    return YES;
}
- (void)AxsLiquidifySetRecipe:(NSDictionary *)recipe frame:(CGRect)frame {
    if(!NSThread.isMainThread)return;
    BOOL changed=![self.AxsLiquidifyRecipe isEqualToDictionary:recipe] || !CGRectEqualToRect(self.AxsLiquidifyGlassFrame,frame);
    self.AxsLiquidifyRecipe=[recipe copy];
    self.AxsLiquidifyGlassFrame=frame;
    if(changed)[self AxsLiquidifyInvalidateFrames];
    [self setNeedsDisplay];
}
- (void)AxsLiquidifySetCaptureSurface:(AxsHomeBackdropGlassTestLiquidifyCaptureSurface *)surface frame:(CGRect)frame {
    if(!NSThread.isMainThread)return;
    self.AxsLiquidifyCaptureSurface=surface;
    self.AxsLiquidifySourceTexture=surface.texture;
    self.AxsLiquidifyGlassFrame=frame;
    [self AxsLiquidifyInvalidateFrames];
    [self setNeedsDisplay];
}
- (BOOL)AxsLiquidifyCaptureSourceView:(UIView *)sourceView excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale glassFrame:(CGRect)glassFrame {
    if(!NSThread.isMainThread||!sourceView||!self.window||sourceView.window!=self.window)return NO;
    [self AxsLiquidifySetCaptureSourceView:sourceView excludingViews:excludedViews scale:scale glassFrame:glassFrame];
    if(_AxsLiquidifyGate.failed)return NO;
    CGRect sourceRect=[self convertRect:self.bounds toView:sourceView];
    if(CGRectIsEmpty(sourceRect))return NO;
    return [self AxsLiquidifyCaptureView:sourceView sourceRect:sourceRect excludingViews:excludedViews scale:scale glassFrame:glassFrame];
}
- (void)AxsLiquidifySetCaptureSourceView:(UIView *)sourceView excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale glassFrame:(CGRect)glassFrame {
    if(!NSThread.isMainThread)return;
    CGRect sourceRect=(sourceView && self.window && sourceView.window==self.window) ?
        [self convertRect:self.bounds toView:sourceView] : CGRectNull;
    BOOL changed=!CGRectEqualToRect(sourceRect,self.AxsLiquidifyEpochSourceRect) || !self.AxsLiquidifyCaptureConfigured || self.AxsLiquidifyCaptureSource!=sourceView ||
        !CGSizeEqualToSize(self.AxsLiquidifyEpochSize,self.drawableSize) ||
        !CGRectEqualToRect(self.AxsLiquidifyEpochBounds,self.bounds) ||
        !CGRectEqualToRect(self.AxsLiquidifyEpochGlassFrame,glassFrame) ||
        self.AxsLiquidifyEpochScale!=scale ||
        ![[NSSet setWithArray:self.AxsLiquidifyCaptureExclusions.allObjects ?: @[]]
          isEqualToSet:[NSSet setWithArray:excludedViews]];
    self.AxsLiquidifyCaptureConfigured=YES;
    self.AxsLiquidifyCaptureSource=sourceView;
    self.AxsLiquidifyCaptureExclusions=[NSHashTable weakObjectsHashTable];
    for(UIView *excluded in excludedViews)[self.AxsLiquidifyCaptureExclusions addObject:excluded];
    self.AxsLiquidifyCaptureScale=scale;
    self.AxsLiquidifyGlassFrame=glassFrame;
    if(changed)[self AxsLiquidifyInvalidateFrames];
}
- (BOOL)AxsLiquidifyCaptureView:(UIView *)view sourceRect:(CGRect)sourceRect excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale glassFrame:(CGRect)glassFrame {
    if(!NSThread.isMainThread||!self.device||!isfinite(scale)||scale<=0||CGRectIsEmpty(sourceRect))return NO;
    size_t width=(size_t)ceil(sourceRect.size.width*scale),height=(size_t)ceil(sourceRect.size.height*scale);
    if(!width||!height)return NO;
    NSMutableArray<AxsHomeBackdropGlassTestLiquidifyCaptureSurface *> *ring=self.AxsLiquidifyCaptureRing;
    BOOL dimensionsChanged=(ring.count>0 && (ring.firstObject.width!=width || ring.firstObject.height!=height));
    if(dimensionsChanged){
        for(AxsHomeBackdropGlassTestLiquidifyCaptureSurface *candidate in ring){
            if(!candidate.isGPUIdle)return NO;
        }
        [ring removeAllObjects];
        self.AxsLiquidifyCaptureSurface=nil;
    }
    AxsHomeBackdropGlassTestLiquidifyCaptureSurface *surface=nil;
    NSUInteger count=ring.count;
    for(NSUInteger offset=0;offset<count;offset++){
        NSUInteger index=(self.AxsLiquidifyCaptureRingCursor+offset)%count;
        AxsHomeBackdropGlassTestLiquidifyCaptureSurface *candidate=ring[index];
        if(candidate.isGPUIdle){surface=candidate;self.AxsLiquidifyCaptureRingCursor=(index+1)%count;break;}
    }
    if(!surface && ring.count<3){
        surface=[[AxsHomeBackdropGlassTestLiquidifyCaptureSurface alloc] initWithDevice:self.device width:width height:height];
        if(!surface){
            [self AxsLiquidifyFailFrame:[self AxsLiquidifyFrameError:11 reason:@"IOSurface capture allocation failed"]];
            return NO;
        }
        [ring addObject:surface];
    }
    if(!surface){
        self.AxsLiquidifyStoredError=[NSError errorWithDomain:@"com.axs.liquidify.base-canvas" code:4 userInfo:@{NSLocalizedDescriptionKey:@"All three IOSurface capture slots are GPU-busy"}];
        return NO;
    }

    if(![surface captureView:view sourceRect:sourceRect excludingViews:excludedViews scale:scale]){
        [self AxsLiquidifyFailFrame:[self AxsLiquidifyFrameError:5 reason:@"Source layer capture failed"]];return NO;
    }
    self.AxsLiquidifyGlassFrame=glassFrame;
    self.AxsLiquidifyCaptureSurface=surface;
    self.AxsLiquidifySourceTexture=surface.texture;
    self.AxsLiquidifyStoredError=nil;
    [self setNeedsDisplay];
    return YES;
}
- (void)drawInMTKView:(MTKView *)view {
    // UIKit capture, the frame gate and the host callback are all main-thread only.
    if(!NSThread.isMainThread)return;
    @autoreleasepool {
        if(_AxsLiquidifyGate.failed || !self.window || self.hidden || self.paused)return;
        AxsHomeBackdropGlassTestLiquidifyCaptureSurface *capture=nil;
        BOOL retained=NO,committed=NO;
        void (^releaseRead)(void)=nil;
        @try {
            if(!self.AxsLiquidifyPipeline||!self.AxsLiquidifyRecipe||!self.AxsLiquidifyQueue)return;
            UIView *source=[self AxsLiquidifyResolvedSourceView];
            if(!source || source.window!=self.window){
                // Tab transitions may briefly detach the selected page; revoke old frames,
                // keep CA visible, and retry rather than latching a transient transition.
                [self AxsLiquidifyInvalidateFrames];return;
            }
            if(![self AxsLiquidifyCaptureSourceView:source excludingViews:self.AxsLiquidifyCaptureExclusions.allObjects ?: @[]
                scale:self.AxsLiquidifyCaptureScale glassFrame:self.AxsLiquidifyGlassFrame]){
                // Busy capture slots are transient; keep CA visible until a fresh frame completes.
                if(!_AxsLiquidifyGate.failed)[self AxsLiquidifyInvalidateFrames];return;
            }
            CGSize size=view.drawableSize;
            id<CAMetalDrawable> drawable=view.currentDrawable;
            MTLRenderPassDescriptor *pass=view.currentRenderPassDescriptor;
            if(!drawable||!pass){[self AxsLiquidifyInvalidateFrames];return;}
            CGFloat scale=size.width/MAX(view.bounds.size.width,1);
            AxsLiquidifyLegacyBaseUniforms uniforms;
            if(!AxsHomeBackdropGlassTestLiquidifyPackLegacyBase(self.AxsLiquidifyRecipe,self.AxsLiquidifyGlassFrame,view.bounds.size,scale,&uniforms)){
                [self AxsLiquidifyFailFrame:[self AxsLiquidifyFrameError:7 reason:@"Base uniform packing failed"]];return;
            }
            id<MTLCommandBuffer> command=[self.AxsLiquidifyQueue commandBuffer];
            id<MTLRenderCommandEncoder> encoder=command ? [command renderCommandEncoderWithDescriptor:pass] : nil;
            if(!command||!encoder){
                [self AxsLiquidifyFailFrame:[self AxsLiquidifyFrameError:8 reason:@"Metal command/encoder unavailable"]];return;
            }
            capture=self.AxsLiquidifyCaptureSurface;
            [capture retainGPURead];retained=(capture!=nil);
            NSLock *readLock=[NSLock new];
            __block BOOL readReleased=NO;
            releaseRead=^{
                [readLock lock];
                if(!readReleased){readReleased=YES;[capture releaseGPURead];}
                [readLock unlock];
            };
            [encoder setRenderPipelineState:self.AxsLiquidifyPipeline];
            [encoder setVertexBytes:&uniforms.b0 length:sizeof(uniforms.b0) atIndex:0];
            [encoder setFragmentTexture:self.AxsLiquidifySourceTexture atIndex:3];
            [encoder setFragmentBytes:&uniforms.b1 length:sizeof(uniforms.b1) atIndex:1];
            [encoder setFragmentBytes:&uniforms.edrHeadroomB6 length:sizeof(float) atIndex:6];
            [encoder drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
            [encoder endEncoding];
            [command presentDrawable:drawable];
            uint64_t generation=_AxsLiquidifyGate.generation;
            uint64_t serial=AxsLiquidifyFrameGateSubmit(&_AxsLiquidifyGate);
            __weak typeof(self) weakSelf=self;
            [command addCompletedHandler:^(id<MTLCommandBuffer> completed){
                if(releaseRead)releaseRead();
                BOOL success=completed.status==MTLCommandBufferStatusCompleted;
                NSError *error=completed.error;
                dispatch_async(dispatch_get_main_queue(),^{
                    __strong typeof(weakSelf) canvas=weakSelf;
                    if(!canvas || generation!=canvas->_AxsLiquidifyGate.generation)return;
                    UIView *currentSource=canvas.AxsLiquidifyCaptureSource;
                    CGRect currentRect=(currentSource && canvas.window && currentSource.window==canvas.window) ?
                        [canvas convertRect:canvas.bounds toView:currentSource] : CGRectNull;
                    if(currentSource!=[canvas AxsLiquidifyResolvedSourceView] ||
                       !currentSource || currentSource.window!=canvas.window ||
                       !CGRectEqualToRect(currentRect,canvas.AxsLiquidifyEpochSourceRect) ||
                       !canvas.window || !CGSizeEqualToSize(size,canvas.drawableSize) ||
                       !CGRectEqualToRect(canvas.AxsLiquidifyEpochBounds,canvas.bounds) ||
                       !CGRectEqualToRect(canvas.AxsLiquidifyEpochGlassFrame,canvas.AxsLiquidifyGlassFrame)){
                        [canvas AxsLiquidifyInvalidateFrames];return;
                    }
                    if(AxsLiquidifyFrameGateComplete(&canvas->_AxsLiquidifyGate,generation,serial,success)){
                        canvas.AxsLiquidifyStoredError=success ? nil : (error ?: [canvas AxsLiquidifyFrameError:9 reason:@"GPU command did not complete successfully"]);
                        [canvas AxsLiquidifyNotifyFrameState];
                    }
                });
            }];
            [command commit];committed=YES;
        } @catch(NSException *exception) {
            if(retained&&!committed){if(releaseRead)releaseRead();else [capture releaseGPURead];}
            [self AxsLiquidifyFailFrame:[self AxsLiquidifyFrameError:10 reason:exception.reason ?: @"Metal encoding exception"]];
        }
    }
}
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {
    (void)view;(void)size;
    if(NSThread.isMainThread)[self AxsLiquidifyInvalidateFrames];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self AxsLiquidifyInvalidateFrames];
    if(!self.window)self.paused=YES;
}
@end
