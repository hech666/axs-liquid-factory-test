#import "AxsLiquidFactoryGlassView.h"
#import "AxsLiquidFactory.h"
#import "AxsLiquidFactoryGraphics.h"
#import "AxsLiquidFactoryZeroCopyBridge.h"
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreFoundation/CoreFoundation.h>
#include <math.h>
#include <string.h>

static void AxsLiquidFactoryCoreCommandBufferDone(id<MTLCommandBuffer> commandBuffer,
                                                    dispatch_semaphore_t permit) {
    (void)commandBuffer;
    dispatch_semaphore_signal(permit);
}

/* Standalone port uses the public Foundation version gate instead of the
 * binary's private weak `_availability_version_check` system entry. */
static BOOL AxsLiquidFactoryCorePlatformAtLeast26_2(void) {
    NSOperatingSystemVersion minimum = { .majorVersion = 26, .minorVersion = 2, .patchVersion = 0 };
    return [[NSProcessInfo processInfo] isOperatingSystemAtLeastVersion:minimum];
}

// Original block invokes at 0x14698/0x14dbc and rounded-mask helper at 0x14ba0
// are not Objective-C methods. ARC regenerates block copy/dispose and the
// captureRootView cleanup tables; the helper below expresses the real mask body.
static CALayer *AxsLiquidFactoryCorePresentationLayer(CALayer *layer) {
    CALayer *presentation = layer.presentationLayer;
    return presentation ?: layer;
}

static void AxsLiquidFactoryCoreApplyRoundedMask(UIView *view) {
    CGRect bounds = view.bounds;
    CGFloat width = CGRectGetWidth(bounds);
    CGFloat height = CGRectGetHeight(bounds);
    if (width <= 0.0 || height <= 0.0) {
        view.layer.mask = nil;
        return;
    }
    // The source uses FCMP + FCSEL(MI); for unordered width, it selects height.
    CGFloat smaller = width < height ? width : height;
    CGFloat radius = smaller * 0.5;
    CAShapeLayer *mask = [CAShapeLayer layer];
    mask.frame = bounds;
    mask.path = [UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:radius].CGPath;
    view.layer.mask = mask;
    view.clipsToBounds = YES;
    view.layer.masksToBounds = YES;
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = kCACornerCurveContinuous;
}

static void AxsLiquidFactoryCoreDrawViewHierarchy(UIView *view, CGContextRef context, CGFloat scale) {
    CGContextScaleCTM(context, scale, scale);
    UIGraphicsPushContext(context);
    @try { [view drawViewHierarchyInRect:view.bounds afterScreenUpdates:NO]; }
    @finally { UIGraphicsPopContext(); }
}

@implementation AxsLiquidFactoryGlassView
@synthesize autoCapture = _autoCapture;
@synthesize prefersRootViewCapture = _prefersRootViewCapture;
@synthesize prefersClippedBackdropCapture = _prefersClippedBackdropCapture;
@synthesize prefersBackdropOnlyCapture = _prefersBackdropOnlyCapture;
@synthesize boostsCoverSheetThumbVisibility = _boostsCoverSheetThumbVisibility;

+ (instancetype)thumbViewWithMagnification:(CGFloat)magnification {
    AxsLiquidFactoryConfiguration c = AxsLiquidFactoryThumbConfiguration(magnification);
    return [[self alloc] initWithLiquidGlass:c];
}

+ (instancetype)lensView {
    return [[self alloc] initWithLiquidGlass:AxsLiquidFactoryLensConfiguration()];
}

+ (instancetype)regularView {
    return [[self alloc] initWithLiquidGlass:AxsLiquidFactoryRegularConfiguration()];
}

- (instancetype)initWithLiquidGlass:(AxsLiquidFactoryConfiguration)configuration {
    AxsLiquidFactoryRenderer *renderer = [AxsLiquidFactoryRenderer shared];
    id<MTLDevice> device = renderer.device;
    if (!device) return nil;
    self = [super initWithFrame:CGRectZero device:device];
    if (!self) return nil;
    memcpy(&_glass, &configuration, sizeof(configuration));
    _autoCapture = YES;
    _backdropView = [[AxsLiquidFactoryBackdropView alloc] init];
    if (((const unsigned char *)&configuration)[408] == 1) {
        AxsLiquidFactoryShadowView *shadow = [[AxsLiquidFactoryShadowView alloc] init];
        [self addSubview:shadow];
        _shadowView = shadow;
    }
    [self setupMetal];
    if (!_commandQueue || !_uniformsBuffer || !_zeroCopyBridge ||
        !_zeroCopyBridge.hasTextureCache) {
        return nil;
    }
    return self;
}

- (void)setupMetal {
    id<MTLDevice> device = self.device;
    if (!device) return;
    _axsFramePermit = dispatch_semaphore_create(1);
    _commandQueue = [device newCommandQueue];
    _uniformsBuffer = [device newBufferWithLength:0x180 options:0];
    _zeroCopyBridge = [[AxsLiquidFactoryZeroCopyBridge alloc] initWithDevice:device];
    self.opaque = NO;
    self.layer.opaque = NO;
    self.backgroundColor = UIColor.clearColor;
    self.contentScaleFactor = UIScreen.mainScreen.scale;
    self.preferredFramesPerSecond = 15;
    self.paused = YES; /* explicit Attach resumes; detached views never capture */
    self.enableSetNeedsDisplay = NO;
}

- (void)axs_liquidfactory_removeBackdropView {
    [_backdropView removeFromSuperview];
}

- (void)willMoveToSuperview:(UIView *)newSuperview {
    if (!newSuperview) { self.paused=YES; [self axs_liquidfactory_removeBackdropView]; }
    [super willMoveToSuperview:newSuperview];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    self.paused=(!self.window || !_autoCapture);
    if (!self.window) [self axs_liquidfactory_removeBackdropView];
}

- (void)dealloc {
    [self axs_liquidfactory_removeBackdropView];
}

- (void)captureBackground {
    if (self.prefersClippedBackdropCapture || self.prefersBackdropOnlyCapture) {
        [self captureBackdrop];
        return;
    }
    if (self.prefersRootViewCapture) {
        [self axs_liquidfactory_removeBackdropView];
        [self captureRootView];
    } else if (AxsLiquidFactoryCorePlatformAtLeast26_2()) {
        [self axs_liquidfactory_removeBackdropView];
        [self captureRootView];
    } else {
        [self captureBackdrop];
    }
}

- (void)captureRootView {
    UIView *first = self.superview;
    if (!first) return;
    UIView *root = first;
    while (root.superview) root = root.superview;

    AxsLiquidFactoryConfiguration *glass = &_glass;
    CGFloat captureSize = glass->backgroundTextureSizeCoefficient;
    CGFloat drawScale = self.layer.contentsScale * glass->backgroundTextureScaleCoefficient;
    CALayer *sourceLayer = AxsLiquidFactoryCorePresentationLayer(self.layer);
    CALayer *rootLayer = root.layer;
    CGRect sourceBounds = sourceLayer.bounds;
    CGRect converted = [sourceLayer convertRect:sourceBounds toLayer:rootLayer];
    CGFloat width = captureSize * converted.size.width;
    CGFloat height = captureSize * converted.size.height;
    CGPoint origin = CGPointMake(CGRectGetMidX(converted) - width * 0.5,
                                 CGRectGetMidY(converted) - height * 0.5);

    __weak AxsLiquidFactoryGlassView *weakSelf = self;
    UIView *capturedRoot = root;
    id<MTLTexture> capturedTexture = [_zeroCopyBridge renderWithActions:^(CGContextRef context) {
        AxsLiquidFactoryGlassView *strongSelf __attribute__((objc_precise_lifetime)) = weakSelf;
        if (!strongSelf) return;
        BOOL wasHidden = strongSelf.hidden;
        strongSelf.hidden = YES;
        @try {
            CGContextScaleCTM(context, drawScale, drawScale);
            CGContextTranslateCTM(context, -origin.x, -origin.y);
            [AxsLiquidFactoryCorePresentationLayer(capturedRoot.layer) renderInContext:context];
        } @finally {
            strongSelf.hidden = wasHidden;
        }
        (void)strongSelf;
    }];
    _backgroundTexture = capturedTexture;
    [self blurTexture];
}

- (void)captureBackdrop {
    UIView *source = self.superview;
    if (!source) return;

    CGFloat sizeCoefficient = _glass.backgroundTextureSizeCoefficient;
    CGFloat scaleCoefficient = _glass.backgroundTextureScaleCoefficient;
    CGFloat contentsScale = self.layer.contentsScale;
    CALayer *sourceLayer = AxsLiquidFactoryCorePresentationLayer(self.layer);
    CALayer *destinationLayer = source.layer;
    CGRect converted = [sourceLayer convertRect:sourceLayer.bounds toLayer:destinationLayer];
    CGFloat width = sizeCoefficient * converted.size.width;
    CGFloat height = sizeCoefficient * converted.size.height;
    CGRect frame = CGRectMake(CGRectGetMidX(converted) - width * 0.5,
                              CGRectGetMidY(converted) - height * 0.5,
                              width, height);
    _backdropView.frame = frame;

    if (self.prefersClippedBackdropCapture) {
        AxsLiquidFactoryCoreApplyRoundedMask(_backdropView);
        AxsLiquidFactoryCoreApplyRoundedMask(self);
    } else {
        _backdropView.clipsToBounds = NO;
        _backdropView.layer.masksToBounds = NO;
        _backdropView.layer.cornerRadius = 0.0;
        _backdropView.layer.mask = nil;
        self.layer.mask = nil;
    }

    if (_backdropView.superview != source) {
        [source insertSubview:_backdropView belowSubview:self];
    }
    CGFloat drawScale = contentsScale * scaleCoefficient;
    AxsLiquidFactoryBackdropView *capturedBackdrop = _backdropView;
    id<MTLTexture> capturedTexture = [_zeroCopyBridge renderWithActions:^(CGContextRef context) {
        // 0x14dbc captures only the retained backdrop plus drawScale; no weak self.
        AxsLiquidFactoryCoreDrawViewHierarchy(capturedBackdrop, context, drawScale);
    }];
    _backgroundTexture = capturedTexture;
    [self blurTexture];
}

- (void)blurTexture {
    if (_glass.backgroundTextureBlurRadius <= 0.0) return;
    id<MTLDevice> device = self.device;
    if (!device || !_backgroundTexture) return;
    id<MTLCommandBuffer> commandBuffer = [_commandQueue commandBuffer];
    if (!commandBuffer) return;
    float sigma = (float)(_glass.backgroundTextureBlurRadius * self.layer.contentsScale);
    MPSImageGaussianBlur *blur = [[MPSImageGaussianBlur alloc] initWithDevice:device sigma:sigma];
    if (!blur) return;
    blur.edgeMode = MPSImageEdgeModeClamp;
    id<MTLTexture> texture = _backgroundTexture;
    [blur encodeToCommandBuffer:commandBuffer inPlaceTexture:&texture fallbackCopyAllocator:nil];
    [commandBuffer commit];
    [commandBuffer waitUntilCompleted];
    if (commandBuffer.status == MTLCommandBufferStatusCompleted && texture)
        _backgroundTexture = texture;
}

- (void)updateUniforms {
    if (!_uniformsBuffer || !_uniformsBuffer.contents) return;
    AxsLiquidFactoryShaderUniforms uniforms;
    memcpy(&uniforms, &_glass.uniforms, sizeof(uniforms));
    CGFloat scale = self.layer.contentsScale;
    CGRect bounds = self.bounds;
    uniforms.resolution[0] = (float)(bounds.size.width * scale);
    uniforms.resolution[1] = (float)(bounds.size.height * scale);
    uniforms.contentsScale = (float)scale;
    uniforms.shapeMergeSmoothness = 0.2f;
    uniforms.rectangleCount = 1;
    memset(uniforms.rectangles, 0, sizeof(uniforms.rectangles));
    uniforms.rectangles[0][0] = (float)bounds.origin.x;
    uniforms.rectangles[0][1] = (float)bounds.origin.y;
    uniforms.rectangles[0][2] = (float)bounds.size.width;
    uniforms.rectangles[0][3] = (float)bounds.size.height;
    uniforms.cornerRadius = (float)self.layer.cornerRadius;

    // The binary tests the flag byte's bit zero, not its truthiness.
    if ((((const unsigned char *)&_glass)[409] & 1u) != 0) {
        memcpy(&uniforms.materialTint, &_glass.tintColor, sizeof(_glass.tintColor));
    } else if (((const unsigned char *)&_glass)[432] == 1) {
        const float lightTint[4] = {0.90235257f, 0.95094872f, 1.0f, 0.80028921f};
        const float darkTint[4] = {0.0f, 0.04958364740014076f, 0.09951775521039963f, 0.79814935f};
        const float *tint = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark
            ? darkTint : lightTint;
        memcpy(&uniforms.materialTint, tint, sizeof(lightTint));
    }
    if (self.boostsCoverSheetThumbVisibility) {
        const float boostedTint[4] = {0.92f, 0.97f, 1.0f, 0.3f};
        memcpy(&uniforms.materialTint, boostedTint, sizeof(boostedTint));
        uniforms.fresnelIntensity = __builtin_fmaxf(uniforms.fresnelIntensity, 0.08f);
        uniforms.fresnelEdgeSharpness = __builtin_fmaxf(uniforms.fresnelEdgeSharpness, 0.25f);
        uniforms.glareIntensity = __builtin_fmaxf(uniforms.glareIntensity, 0.045f);
        uniforms.glareEdgeSharpness = __builtin_fmaxf(uniforms.glareEdgeSharpness, -0.08f);
    }
    memcpy(_uniformsBuffer.contents, &uniforms, sizeof(uniforms));
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _shadowView.frame=self.bounds;
    /* Buffer allocation/uniform writes are deferred to the guarded draw slot. */
}

- (void)drawRect:(CGRect)dirtyRect {
    (void)dirtyRect;
    if (!NSThread.isMainThread || !self.window || self.hidden || self.alpha <= 0.001 || !_axsFramePermit) { return;
    }
    CGFloat scale=self.layer.contentsScale*_glass.backgroundTextureSizeCoefficient*_glass.backgroundTextureScaleCoefficient;
    CGFloat w=scale*self.bounds.size.width, h=scale*self.bounds.size.height;
    if (!isfinite(w) || !isfinite(h) || w<1.0 || h<1.0 || w>4096.0 || h>4096.0 || w*h>8388608.0) { return;
    }
    if (dispatch_semaphore_wait(_axsFramePermit, DISPATCH_TIME_NOW)!=0) { return;
    }
    BOOL queued=NO;
    @try {
        NSInteger width=(NSInteger)w,height=(NSInteger)h;
        if (width!=_axsCaptureWidth || height!=_axsCaptureHeight) {
            _backgroundTexture=nil;
            if (![_zeroCopyBridge setupBufferWithWidth:width height:height]) { return;
            }
            _axsCaptureWidth=width; _axsCaptureHeight=height;
        }
        [self updateUniforms];
        if (_autoCapture) [self captureBackground];
        id<CAMetalDrawable> drawable=self.currentDrawable;
        MTLRenderPassDescriptor *descriptor=self.currentRenderPassDescriptor;
        id<MTLRenderPipelineState> pipeline=AxsLiquidFactoryRenderer.shared.pipelineState;
        if (!drawable || !descriptor || !pipeline || !_uniformsBuffer || !_uniformsBuffer.contents || !_backgroundTexture) return;
        id<MTLCommandBuffer> cb=[_commandQueue commandBuffer];
        if (!cb) return;
        id<MTLRenderCommandEncoder> encoder=[cb renderCommandEncoderWithDescriptor:descriptor];
        if (!encoder) return;
        [encoder setRenderPipelineState:pipeline];
        [encoder setFragmentBuffer:_uniformsBuffer offset:0 atIndex:0];
        [encoder setFragmentTexture:_backgroundTexture atIndex:0];
        [encoder drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
        [encoder endEncoding];
        [cb presentDrawable:drawable];
        dispatch_semaphore_t permit=_axsFramePermit;
        AxsLiquidFactoryZeroCopyBridge *bridgeOwner=_zeroCopyBridge;
        id<MTLBuffer> uniformOwner=_uniformsBuffer;
        [cb addCompletedHandler:^(id<MTLCommandBuffer> completed) {
            /* Retain CVMetalTexture owner and uniform resource through GPU completion. */
            (void)bridgeOwner.hasTextureCache; (void)uniformOwner.length;
            AxsLiquidFactoryCoreCommandBufferDone(completed,permit);
        }];
        queued=YES;
        [cb commit];
    } @catch (NSException *exception) {
        self.paused=YES; _autoCapture=NO;
        [self axs_liquidfactory_removeBackdropView];
        NSLog(@"[AxsHomeBackdropGlassTest] capture paused: %@",exception.name);
    } @finally {
        if (!queued) dispatch_semaphore_signal(_axsFramePermit);
    }
}

@end
