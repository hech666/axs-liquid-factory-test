#import "AxsLiquidFactoryGraphics.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>
#import "AxsLiquidFactoryEmbeddedShaders.inc"

@implementation AxsLiquidFactoryBackdropView
// +layerClass, IMP 0x130ac: NSClassFromString and CALayer fallback.
+ (Class)layerClass {
    Class AxsLiquidFactoryLayerClass = NSClassFromString(@"CABackdropLayer");
    return AxsLiquidFactoryLayerClass ? AxsLiquidFactoryLayerClass : [CALayer class];
}
// -init, IMP 0x130ec. The original suppresses KVC exceptions.
- (instancetype)init {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.userInteractionEnabled = NO;
        @try {
            [self.layer setValue:(__bridge id)kCFBooleanFalse forKey:@"layerUsesCoreImageFilters"];
            [self.layer setValue:(__bridge id)kCFBooleanTrue forKey:@"windowServerAware"];
            [self.layer setValue:[[NSUUID UUID] UUIDString] forKey:@"groupName"];
        } @catch (__unused NSException *AxsLiquidFactoryException) {
            // 0x13234..0x1323c: objc_begin_catch, objc_end_catch; return self.
        }
    }
    return self;
}
@end

@implementation AxsLiquidFactoryShadowView
// -init, IMP 0x13240.
- (instancetype)init {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.layer.compositingFilter = @"multiplyBlendMode";
    }
    return self;
}
// -layoutSubviews, IMP 0x1330c. Preserve both inset values and original radius.
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect AxsLiquidFactoryBounds = self.bounds;
    CGFloat AxsLiquidFactoryRadius = AxsLiquidFactoryBounds.size.height * 0.5;
    UIBezierPath *AxsLiquidFactoryOuter = [UIBezierPath
        bezierPathWithRoundedRect:CGRectInset(AxsLiquidFactoryBounds, -1.0, -1.75)
        cornerRadius:AxsLiquidFactoryRadius];
    UIBezierPath *AxsLiquidFactoryInner = [[UIBezierPath
        bezierPathWithRoundedRect:CGRectInset(AxsLiquidFactoryBounds, 0.0, 1.75)
        cornerRadius:AxsLiquidFactoryRadius] bezierPathByReversingPath];
    [AxsLiquidFactoryOuter appendPath:AxsLiquidFactoryInner];
    self.layer.shadowPath = AxsLiquidFactoryOuter.CGPath;
    self.layer.shadowRadius = 3.5;
    // Binary float at file offset 0x50ce0 = cd cc 4c 3e.
    self.layer.shadowOpacity = 0.2f;
    self.layer.shadowOffset = CGSizeMake(0.0, 5.5);
}
@end

@implementation AxsLiquidFactoryRenderer
@synthesize device = _device;
@synthesize pipelineState = _pipelineState;
// +shared, IMP 0x138d0; once thunk 0x41df4; block invoke 0x13914.
+ (instancetype)shared {
    static AxsLiquidFactoryRenderer *AxsLiquidFactorySharedRenderer;
    static dispatch_once_t AxsLiquidFactorySharedRendererOnce;
    dispatch_once(&AxsLiquidFactorySharedRendererOnce, ^{
        // The original names this concrete class, not the receiver subclass.
        AxsLiquidFactorySharedRenderer = [[AxsLiquidFactoryRenderer alloc] init];
    });
    return AxsLiquidFactorySharedRenderer;
}
// -init, IMP 0x13954. All failure cases return nil, not an inert renderer.
- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    _device = MTLCreateSystemDefaultDevice();
    if (!_device) {
        NSLog(@"[AxsLiquidFactory] Metal not supported");
        return nil;
    }
    NSString *AxsLiquidFactoryVertexSource = [NSString stringWithUTF8String:AxsLiquidFactoryVertexMetal];
    NSString *AxsLiquidFactoryFragmentSource = [NSString stringWithUTF8String:AxsLiquidFactoryFragmentMetal];
    NSError *AxsLiquidFactoryError = nil;
    id<MTLLibrary> AxsLiquidFactoryVertexLibrary = [_device
        newLibraryWithSource:AxsLiquidFactoryVertexSource options:nil error:&AxsLiquidFactoryError];
    if (!AxsLiquidFactoryVertexLibrary) {
        NSLog(@"[AxsLiquidFactory] vertex shader compile failed: %@", AxsLiquidFactoryError);
        return nil;
    }
    id<MTLLibrary> AxsLiquidFactoryFragmentLibrary = [_device
        newLibraryWithSource:AxsLiquidFactoryFragmentSource options:nil error:&AxsLiquidFactoryError];
    if (!AxsLiquidFactoryFragmentLibrary) {
        NSLog(@"[AxsLiquidFactory] fragment shader compile failed: %@", AxsLiquidFactoryError);
        return nil;
    }
    id<MTLFunction> AxsLiquidFactoryVertexFunction = [AxsLiquidFactoryVertexLibrary newFunctionWithName:@"fullscreenQuad"];
    id<MTLFunction> AxsLiquidFactoryFragmentFunction = [AxsLiquidFactoryFragmentLibrary newFunctionWithName:@"liquidGlassEffect"];
    if (!AxsLiquidFactoryVertexFunction || !AxsLiquidFactoryFragmentFunction) {
        NSLog(@"[AxsLiquidFactory] shader functions missing");
        return nil;
    }
    MTLRenderPipelineDescriptor *AxsLiquidFactoryDescriptor = [[MTLRenderPipelineDescriptor alloc] init];
    AxsLiquidFactoryDescriptor.vertexFunction = AxsLiquidFactoryVertexFunction;
    AxsLiquidFactoryDescriptor.fragmentFunction = AxsLiquidFactoryFragmentFunction;
    AxsLiquidFactoryDescriptor.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm; // 0x50
    _pipelineState = [_device newRenderPipelineStateWithDescriptor:AxsLiquidFactoryDescriptor error:&AxsLiquidFactoryError];
    if (!_pipelineState) {
        NSLog(@"[AxsLiquidFactory] pipeline state creation failed: %@", AxsLiquidFactoryError);
        return nil;
    }
    return self;
}
// Getter IMPs: device 0x13c28, pipelineState 0x13c30.
// ARC emits .cxx_destruct (original IMP 0x13c38) for both strong ivars.
@end
