// Offline instruction recovery. ARC; no hooks, constructor, selector stub or fallback.
#import "AxsIslandFolderLiquidNativeView.h"
#import "AxsIslandFolderLiquidNativeInternal.h"
#import "AxsIslandFolderLiquidNativeBackend.h"
#include <math.h>
#include <string.h>
#import <objc/runtime.h>
#if !__has_feature(objc_arc)
#error View implementation requires ARC
#endif
#include "AxsIslandFolderLiquidNativeAssets.h"

char AxsIslandFolderLiquidNativeAnimationTokenMapKey;
static NSCache *AxsIslandFolderLiquidNative_MeshCache;
static id AxsIslandFolderLiquidNative_LightLUT;
static id AxsIslandFolderLiquidNative_DarkLUT;
static dispatch_once_t AxsIslandFolderLiquidNative_LUTOnce;
static UIImage *AxsIslandFolderLiquidNative_EdgeAttenuationImage;
static UIImage *AxsIslandFolderLiquidNative_EdgeAdditionImage;
static UIImage *AxsIslandFolderLiquidNative_EdgeDarkeningImage;
static dispatch_once_t AxsIslandFolderLiquidNative_AssetsOnce;

// 0x13718, fmaxnm + fcsel clamp, followed by the original platform test.
static double AxsIslandFolderLiquidNative_GlassBlur(NSInteger style, NSInteger scope, NSDictionary *configuration) {
    double r = AxsIslandFolderLiquidNativeDefaultNumber(configuration,@"blurRadius",
                                    (NSUInteger)(scope-1) < 2 ? 0.0 : 2.0);
    r = fmax(r,0.0); if (r > 10.0) r = 10.0;
    if (style == 1 && !AxsIslandFolderLiquidNativeIsOperatingSystemAtLeast(2,17,0,0)) r *= 3.0;
    return r;
}
// 0x13de4: exceptions return NO; nil receiver/empty key are not success.
static BOOL AxsIslandFolderLiquidNative_GlassSet(id receiver, NSString *key, id value) {
    if (!receiver || !key.length) return NO;
    @try { [receiver setValue:value forKey:key]; return YES; }
    @catch (NSException *exception) { (void)exception; return NO; }
}
// 0x137c0: key PATH, with a distinct catch boundary.
static void AxsIslandFolderLiquidNative_GlassSetBlur(id layer, NSNumber *radius) {
    if (!layer || ![@"filters.gaussianBlur.inputRadius" length]) return;
    @try { [layer setValue:radius forKeyPath:@"filters.gaussianBlur.inputRadius"]; }
    @catch (NSException *exception) { (void)exception; }
}
// 0x16db8: NSInvocation, not an unchecked objc_msgSend to CAFilter.
static id AxsIslandFolderLiquidNative_GlassFilter(NSString *name) {
    Class cls=NSClassFromString(@"CAFilter");
    SEL sel=NSSelectorFromString(@"filterWithName:");
    if (!cls || !sel || ![cls respondsToSelector:sel]) return nil;
    NSMethodSignature *sig=[cls methodSignatureForSelector:sel];
    if (!sig) return nil;
    NSInvocation *inv=[NSInvocation invocationWithMethodSignature:sig];
    inv.target=cls; inv.selector=sel;
    if (sig.numberOfArguments!=3 || sig.methodReturnLength!=sizeof(id)) return nil;
    @try { [inv setArgument:&name atIndex:2]; [inv invoke]; }
    @catch (NSException *exception) { (void)exception; return nil; }
    __unsafe_unretained id value=nil;
    [inv getReturnValue:&value];
    return value;
}

// 0x5e1e0 / block invoke 0x16f00: dispatch_once decodes the three exact
// embedded PNG byte ranges at original VAs 0x697b0, 0x6a8c0, and 0x6c4cb.
static __attribute__((used)) void AxsIslandFolderLiquidNative_GlassPrepareNativeRefractionAssets(void) {
    dispatch_once(&AxsIslandFolderLiquidNative_AssetsOnce, ^{
        {
            NSData *data0=[NSData dataWithBytes:AxsIslandFolderLiquidNative_GlassNativeRefractionPNG0
                                          length:sizeof(AxsIslandFolderLiquidNative_GlassNativeRefractionPNG0)];
            AxsIslandFolderLiquidNative_EdgeAttenuationImage=[UIImage imageWithData:data0 scale:3.0];
        }
        {
            NSData *data1=[NSData dataWithBytes:AxsIslandFolderLiquidNative_GlassNativeRefractionPNG1
                                          length:sizeof(AxsIslandFolderLiquidNative_GlassNativeRefractionPNG1)];
            AxsIslandFolderLiquidNative_EdgeAdditionImage=[UIImage imageWithData:data1 scale:3.0];
        }
        {
            NSData *data2=[NSData dataWithBytes:AxsIslandFolderLiquidNative_GlassNativeRefractionPNG2
                                          length:sizeof(AxsIslandFolderLiquidNative_GlassNativeRefractionPNG2)];
            AxsIslandFolderLiquidNative_EdgeDarkeningImage=[UIImage imageWithData:data2 scale:3.0];
        }
    });
}

// 0x13238: missing class returns nil without entering the allocation call.
static CALayer *AxsIslandFolderLiquidNative_GlassNativeBackdrop(void) {
    Class cls=NSClassFromString(@"CABackdropLayer");
    @try { return cls ? [[cls alloc] init] : nil; }
    @catch (NSException *exception) { (void)exception; return nil; }
}

// Complete 0x16640..0x167c0 block, including nil-image cleanup branches.
static UIImage *AxsIslandFolderLiquidNative_GlassNativeOuterMask(CGSize size,double radius,double scale) {
    NSUInteger width=AxsIslandFolderLiquidNative_GlassNativeCeilUnsigned(size.width*scale);
    NSUInteger height=AxsIslandFolderLiquidNative_GlassNativeCeilUnsigned(size.height*scale);
    if (width<=1) width=1;
    if (height<=1) height=1;
    uint32_t *pixels=calloc(width*height,4);
    if (!pixels) return nil;
    for (NSUInteger y=0;y<height;y++) for (NSUInteger x=0;x<width;x++) {
        double distance=AxsIslandFolderLiquidNative_GlassNativeRoundedRectDistance(
            ((double)x+0.5)/scale,((double)y+0.5)/scale,
            size.width,size.height,radius);
        double alpha=0.0;
        if (distance<=0.0) alpha=(fmax(distance+1.0,0.0)*0.6)*255.0;
        // FRINTX followed by FCVTZS; replicate the low byte into RGBA.
        uint32_t byte=(uint32_t)(int64_t)rint(alpha)&255;
        pixels[y*width+x]=byte*0x01010101u;
    }
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGContextRef context=CGBitmapContextCreate(pixels,width,height,8,width*4,
        space,(CGBitmapInfo)0x4001);
    UIImage *image=nil;
    if (context) {
        CGImageRef cg=CGBitmapContextCreateImage(context);
        if (cg) {
            image=[UIImage imageWithCGImage:cg scale:scale orientation:0];
            CGImageRelease(cg);
        }
        CGContextRelease(context);
    }
    CGColorSpaceRelease(space);
    free(pixels);
    return image;
}

// 0x133a8: nil != transparent, and the four-decimal quantization is intentional.
static NSString *AxsIslandFolderLiquidNative_GlassColorSignature(UIColor *color) {
    if (!color) return @"nil";
    CGFloat r=0,g=0,b=0,a=0,w=0;
    if (![color getRed:&r green:&g blue:&b alpha:&a] && [color getWhite:&w alpha:&a])
        r=g=b=w;
    return [NSString stringWithFormat:@"%.4f:%.4f:%.4f:%.4f",r,g,b,a];
}
// 0x13f6c + block 0x1b9d0. The ellipse uses DIAMETER, not radius.
static UIImage *AxsIslandFolderLiquidNative_GlassFillImage(double diameter, UIColor *color) {
    double side=fmax(diameter+0.0,2.0);
    UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side,side)];
    UIImage *image=[renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef cg=context.CGContext;
        CGContextClearRect(cg,CGRectMake(0,0,side,side));
        CGContextSetBlendMode(cg,kCGBlendModeCopy);
        CGContextSetFillColorWithColor(cg,color.CGColor);
        CGContextFillEllipseInRect(cg,CGRectMake(0,0,diameter,diameter));
        CGContextSetBlendMode(cg,kCGBlendModeNormal);
    }];
    double half=side*0.5;
    return [image resizableImageWithCapInsets:UIEdgeInsetsMake(half,half,half,half)];
}
// ARM b.hi after fcmp includes unordered. Do not silently substitute ordinary >.
static BOOL AxsIslandFolderLiquidNative_GlassDimension(double v) { return !(v <= 1.0); }
// 0x13a04: cache and preference policy; the geometry backend remains an explicit dependency.
static id AxsIslandFolderLiquidNative_GlassMesh(CGSize size,double radius,NSInteger scope,NSNumber *strengthOverride,NSNumber *heightOverride,NSDictionary *configuration) {
    if (!AxsIslandFolderLiquidNative_GlassDimension(size.width) || !AxsIslandFolderLiquidNative_GlassDimension(size.height)) return nil;
    double strength=strengthOverride ? strengthOverride.doubleValue :
        AxsIslandFolderLiquidNativeDefaultNumber(configuration,@"refractionStrength",
                               scope==1 ? 50.0 : scope==2 ? radius : 20.0);
    double edge;
    if (heightOverride) edge=heightOverride.doubleValue;
    else {
        edge=AxsIslandFolderLiquidNativeDefaultNumber(configuration,@"refractionEdgeDistance",
                                  scope==2 ? radius*0.5 : scope==1 ? 38.0 : 12.0);
        if (scope!=2) { edge=fmax(edge,1.0); if (edge>64.0) edge=64.0; }
    }
    double outer=AxsIslandFolderLiquidNativeDefaultNumber(configuration,@"refractionOuterEdgeDistance",scope==1?2.5:2.0);
    outer=fmax(outer,0.0); if (outer>16.0) outer=16.0;
    double res=AxsIslandFolderLiquidNativeDefaultNumber(configuration,@"meshCornerResolution",12.0);
    res=fmax(res,4.0); if (res>14.0) res=14.0;
    NSInteger resolution=(NSInteger)round(res); // fcvtas, ties away from zero
    if (![NSThread isMainThread])
        return AxsIslandFolderLiquidNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution,scope==2);
    if (!AxsIslandFolderLiquidNative_MeshCache) {
        AxsIslandFolderLiquidNative_MeshCache=[NSCache new]; AxsIslandFolderLiquidNative_MeshCache.countLimit=128;
    }
    NSString *key=[[NSString stringWithFormat:@"%.1fx%.1f@%.1f#%.3f/%.3f/%.3f/%ld",
        round(size.width+size.width)*0.5,round(size.height+size.height)*0.5,
        round(radius+radius)*0.5,strength,edge,outer,(long)resolution]
        stringByAppendingFormat:@"/native:%d",scope==2];
    id mesh=[AxsIslandFolderLiquidNative_MeshCache objectForKey:key];
    if (!mesh) {
        mesh=AxsIslandFolderLiquidNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution,scope==2);
        if (mesh) [AxsIslandFolderLiquidNative_MeshCache setObject:mesh forKey:key];
    }
    return mesh;
}

// 0x1ba6c, called by once thunk 0x5e208: original 32^3 LUTs.
static void AxsIslandFolderLiquidNative_GlassPrepareLUT(void) {
    dispatch_once(&AxsIslandFolderLiquidNative_LUTOnce, ^{
        for (NSUInteger variant=0;variant<2;variant++) {
            NSMutableArray *values=[NSMutableArray arrayWithCapacity:0x20000];
            for (NSUInteger b=0;b<32;b++) for (NSUInteger g=0;g<32;g++) for (NSUInteger r=0;r<32;r++) {
                double rgb[3]={(double)r/31.0,(double)g/31.0,(double)b/31.0};
                double luminance=fma(rgb[2],0.0722,fma(rgb[0],0.2126,rgb[1]*0.7152));
                double attenuation=fma(-luminance,variant ? 0.4 : 0.06,1.0);
                if (attenuation>1.0) attenuation=1.0;
                attenuation=fmax(attenuation,0.0);
                double saturation=fma(1.0-attenuation,0.3,1.0);
                for (NSUInteger c=0;c<3;c++)
                    [values addObject:@(attenuation*fma(rgb[c]-luminance,saturation,luminance))];
                [values addObject:@1.0];
            }
            id filter=AxsIslandFolderLiquidNative_GlassFilter(@"lut"); AxsIslandFolderLiquidNative_GlassSet(filter,@"inputValues",values);
            if (variant==0) AxsIslandFolderLiquidNative_LightLUT=filter;
            else AxsIslandFolderLiquidNative_DarkLUT=filter;
        }
    });
}


static BOOL AxsIslandFolderLiquidNativeAttachedMeshMatches(id attached,id expected) {
    if (!attached || !expected) return NO;
    Class cls=NSClassFromString(@"CAMeshTransform") ?: NSClassFromString(@"CAMutableMeshTransform");
    if (!cls || ![attached isKindOfClass:cls]) return NO;
    if (attached==expected || [attached isEqual:expected]) return YES;
    // Some OS releases copy mesh values; accept a structurally matching copy.
    @try {
        NSNumber *av=[attached valueForKey:@"vertexCount"],*ev=[expected valueForKey:@"vertexCount"];
        NSNumber *af=[attached valueForKey:@"faceCount"],*ef=[expected valueForKey:@"faceCount"];
        return [av isKindOfClass:NSNumber.class] && [ev isKindOfClass:NSNumber.class] &&
            [af isKindOfClass:NSNumber.class] && [ef isKindOfClass:NSNumber.class] &&
            av.unsignedLongLongValue>0 && af.unsignedLongLongValue>0 && [av isEqual:ev] && [af isEqual:ef];
    } @catch (NSException *exception) { (void)exception; return NO; }
}

static BOOL AxsIslandFolderLiquidNativeFilterStructure(CALayer *layer,BOOL needsMatrix,double expectedRadius) {
    @try {
        id objects=[layer valueForKey:@"filters"];
        if (![objects isKindOfClass:NSArray.class]) return NO;
        BOOL blur=NO,matrix=NO;
        for (id filter in objects) {
            if (![filter isKindOfClass:NSClassFromString(@"CAFilter")]) return NO;
            NSString *name=[filter valueForKey:@"name"];
            if ([name isEqualToString:@"gaussianBlur"]) {
                id radius=[filter valueForKey:@"inputRadius"];
                blur=[radius respondsToSelector:@selector(doubleValue)] && isfinite([radius doubleValue]) &&
                    fabs([radius doubleValue]-expectedRadius)<0.0001;
            } else if ([name isEqualToString:@"colorMatrix"]) {
                id value=[filter valueForKey:@"inputColorMatrix"];
                matrix=[value isKindOfClass:NSValue.class] &&
                    strcmp([value objCType],"{CAColorMatrix=ffffffffffffffffffff}")==0;
            }
        }
        return blur && (!needsMatrix || matrix);
    } @catch (NSException *exception) { (void)exception; return NO; }
}

@implementation AxsIslandFolderLiquidNativeView
+ (nullable instancetype)axs_homeBackdropCreateWithFrame:(CGRect)frame {
    if (![NSThread isMainThread]) return nil;
    @try { return [[self alloc] initWithFrame:frame]; }
    @catch (NSException *exception) { (void)exception; return nil; }
}
@synthesize AxsIslandFolderLiquidNative_contentView=_AxsIslandFolderLiquidNative_contentView, AxsIslandFolderLiquidNative_manualBackdropView=_AxsIslandFolderLiquidNative_manualBackdropView;
@synthesize AxsIslandFolderLiquidNative_backdropLayer=_AxsIslandFolderLiquidNative_backdropLayer, AxsIslandFolderLiquidNative_shadowView=_AxsIslandFolderLiquidNative_shadowView, AxsIslandFolderLiquidNative_foregroundView=_AxsIslandFolderLiquidNative_foregroundView;
@synthesize AxsIslandFolderLiquidNative_directionalBorderLayer=_AxsIslandFolderLiquidNative_directionalBorderLayer, AxsIslandFolderLiquidNative_directionalBorderMaskLayer=_AxsIslandFolderLiquidNative_directionalBorderMaskLayer;
@synthesize AxsIslandFolderLiquidNative_cachedShellPrepared=_AxsIslandFolderLiquidNative_cachedShellPrepared, AxsIslandFolderLiquidNative_cachedCornerRadius=_AxsIslandFolderLiquidNative_cachedCornerRadius, AxsIslandFolderLiquidNative_cachedIsDark=_AxsIslandFolderLiquidNative_cachedIsDark;
@synthesize AxsIslandFolderLiquidNative_cachedStyle=_AxsIslandFolderLiquidNative_cachedStyle, AxsIslandFolderLiquidNative_cachedUsesManualBackdrop=_AxsIslandFolderLiquidNative_cachedUsesManualBackdrop;
@synthesize AxsIslandFolderLiquidNative_cachedMeshEnabled=_AxsIslandFolderLiquidNative_cachedMeshEnabled, AxsIslandFolderLiquidNative_cachedMeshSize=_AxsIslandFolderLiquidNative_cachedMeshSize;
@synthesize AxsIslandFolderLiquidNative_cachedMeshCornerRadius=_AxsIslandFolderLiquidNative_cachedMeshCornerRadius, AxsIslandFolderLiquidNative_cachedMeshUsesManualBackdrop=_AxsIslandFolderLiquidNative_cachedMeshUsesManualBackdrop;
@synthesize AxsIslandFolderLiquidNative_cachedMeshTransform=_AxsIslandFolderLiquidNative_cachedMeshTransform;
@synthesize AxsIslandFolderLiquidNative_outerRefractionBackdrop=_AxsIslandFolderLiquidNative_outerRefractionBackdrop, AxsIslandFolderLiquidNative_outerRefractionMask=_AxsIslandFolderLiquidNative_outerRefractionMask;
@synthesize AxsIslandFolderLiquidNative_nativeOuterContainer=_AxsIslandFolderLiquidNative_nativeOuterContainer, AxsIslandFolderLiquidNative_nativeRingShadow=_AxsIslandFolderLiquidNative_nativeRingShadow;
@synthesize AxsIslandFolderLiquidNative_nativeRingShadowClip=_AxsIslandFolderLiquidNative_nativeRingShadowClip, AxsIslandFolderLiquidNative_nativeAmbientShadow=_AxsIslandFolderLiquidNative_nativeAmbientShadow;
@synthesize AxsIslandFolderLiquidNative_nativeAmbientShadowClip=_AxsIslandFolderLiquidNative_nativeAmbientShadowClip, AxsIslandFolderLiquidNative_nativeEdgeAttenuation=_AxsIslandFolderLiquidNative_nativeEdgeAttenuation;
@synthesize AxsIslandFolderLiquidNative_nativeEdgeAddition=_AxsIslandFolderLiquidNative_nativeEdgeAddition, AxsIslandFolderLiquidNative_nativeEdgeDarkening=_AxsIslandFolderLiquidNative_nativeEdgeDarkening;
@synthesize AxsIslandFolderLiquidNative_nativeEdgeDarkMask=_AxsIslandFolderLiquidNative_nativeEdgeDarkMask, AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop=_AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop;
@synthesize AxsIslandFolderLiquidNative_nativeEdgeAdditionImage=_AxsIslandFolderLiquidNative_nativeEdgeAdditionImage, AxsIslandFolderLiquidNative_nativeInnerMaterial=_AxsIslandFolderLiquidNative_nativeInnerMaterial;
@synthesize AxsIslandFolderLiquidNative_nativeSourceBackdrop=_AxsIslandFolderLiquidNative_nativeSourceBackdrop, AxsIslandFolderLiquidNative_nativeFillExtreme=_AxsIslandFolderLiquidNative_nativeFillExtreme, AxsIslandFolderLiquidNative_nativeFillNormal=_AxsIslandFolderLiquidNative_nativeFillNormal;
@synthesize AxsIslandFolderLiquidNative_outerRefractionSize=_AxsIslandFolderLiquidNative_outerRefractionSize, AxsIslandFolderLiquidNative_outerRefractionRadius=_AxsIslandFolderLiquidNative_outerRefractionRadius;
@synthesize AxsIslandFolderLiquidNative_outerRefractionScale=_AxsIslandFolderLiquidNative_outerRefractionScale, AxsIslandFolderLiquidNative_outerRefractionIsDark=_AxsIslandFolderLiquidNative_outerRefractionIsDark;
@synthesize AxsIslandFolderLiquidNative_cachedFillColorSignature=_AxsIslandFolderLiquidNative_cachedFillColorSignature, AxsIslandFolderLiquidNative_cachedShellEnabled=_AxsIslandFolderLiquidNative_cachedShellEnabled;
@synthesize AxsIslandFolderLiquidNative_loggedBackdropUnavailable=_AxsIslandFolderLiquidNative_loggedBackdropUnavailable, AxsIslandFolderLiquidNative_loggedMeshUnavailable=_AxsIslandFolderLiquidNative_loggedMeshUnavailable;
@synthesize AxsIslandFolderLiquidNative_loggedMeshApplyFailed=_AxsIslandFolderLiquidNative_loggedMeshApplyFailed, AxsIslandFolderLiquidNative_meshEnabled=_AxsIslandFolderLiquidNative_meshEnabled;
@synthesize AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences=_AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences, AxsIslandFolderLiquidNative_usesTabBarPreferences=_AxsIslandFolderLiquidNative_usesTabBarPreferences;
@synthesize glassFillColorOverride=_glassFillColorOverride, blurRadiusOverride=_blurRadiusOverride;
@synthesize refractionStrengthOverride=_refractionStrengthOverride, refractionHeightOverride=_refractionHeightOverride;
@synthesize backdropColorMatrixOverride=_backdropColorMatrixOverride, AxsIslandFolderLiquidNative_glassShellEnabled=_AxsIslandFolderLiquidNative_glassShellEnabled;
@synthesize AxsIslandFolderLiquidNative_directionalBorderEnabled=_AxsIslandFolderLiquidNative_directionalBorderEnabled;

// 0x12b94. Gate failure (including backdrop allocation failure) returns nil.
- (instancetype)initWithFrame:(CGRect)frame {
    if (![NSThread isMainThread] || !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        !isfinite(frame.origin.x) || !isfinite(frame.origin.y) || frame.size.width<0 || frame.size.height<0) return nil;
    self=[super initWithFrame:frame];
    if (!self || !NSClassFromString(@"CABackdropLayer") || !NSClassFromString(@"CAFilter") ||
        !NSSelectorFromString(@"filterWithName:") || !NSClassFromString(@"CAMutableMeshTransform") ||
        !NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:")) return nil;
    self.userInteractionEnabled=NO; self.backgroundColor=UIColor.clearColor;
    self.opaque=NO; self.clipsToBounds=NO; self.AxsIslandFolderLiquidNative_meshEnabled=YES; self.AxsIslandFolderLiquidNative_glassShellEnabled=YES;
    self.AxsIslandFolderLiquidNative_contentView=[[UIView alloc] initWithFrame:CGRectZero];
    self.AxsIslandFolderLiquidNative_contentView.userInteractionEnabled=NO; self.AxsIslandFolderLiquidNative_contentView.opaque=NO; self.AxsIslandFolderLiquidNative_contentView.clipsToBounds=YES;
    [self addSubview:self.AxsIslandFolderLiquidNative_contentView];
    self.AxsIslandFolderLiquidNative_manualBackdropView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsIslandFolderLiquidNative_manualBackdropView.userInteractionEnabled=NO; self.AxsIslandFolderLiquidNative_manualBackdropView.contentMode=UIViewContentModeScaleToFill;
    self.AxsIslandFolderLiquidNative_manualBackdropView.hidden=YES; [self.AxsIslandFolderLiquidNative_contentView addSubview:self.AxsIslandFolderLiquidNative_manualBackdropView];
    self.AxsIslandFolderLiquidNative_backdropLayer=AxsIslandFolderLiquidNative_GlassNativeBackdrop(); // helper 0x13238
    if (!self.AxsIslandFolderLiquidNative_backdropLayer) return nil;
    [self.AxsIslandFolderLiquidNative_contentView.layer addSublayer:self.AxsIslandFolderLiquidNative_backdropLayer];
    self.AxsIslandFolderLiquidNative_foregroundView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsIslandFolderLiquidNative_foregroundView.userInteractionEnabled=NO; self.AxsIslandFolderLiquidNative_foregroundView.opaque=NO;
    [self addSubview:self.AxsIslandFolderLiquidNative_foregroundView];
    self.AxsIslandFolderLiquidNative_directionalBorderLayer=[CAGradientLayer layer];
    self.AxsIslandFolderLiquidNative_directionalBorderLayer.startPoint=CGPointMake(0,0); self.AxsIslandFolderLiquidNative_directionalBorderLayer.endPoint=CGPointMake(1,1);
    self.AxsIslandFolderLiquidNative_directionalBorderLayer.locations=@[@0.0,@0.18,@0.42,@0.58,@0.82,@1.0];
    self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer=[CALayer layer];
    self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer.borderColor=UIColor.whiteColor.CGColor;
    self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer.borderWidth=0.65;
    self.AxsIslandFolderLiquidNative_directionalBorderLayer.mask=self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer;
    [self.AxsIslandFolderLiquidNative_foregroundView.layer addSublayer:self.AxsIslandFolderLiquidNative_directionalBorderLayer];
    self.AxsIslandFolderLiquidNative_directionalBorderEnabled=YES;
    [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:0];
    // Probe both filters and a real mesh attachment; never substitute a flat renderer.
    if (!_AxsIslandFolderLiquidNative_filtersConfigured || !AxsIslandFolderLiquidNativeFilterStructure(self.AxsIslandFolderLiquidNative_backdropLayer,YES,2.0)) return nil;
    if (!AxsIslandFolderLiquidNative_GlassFilter(@"colorMatrix")) return nil;
    id probe=AxsIslandFolderLiquidNativeCreateMesh(8,8,4,20,12,2,12,NO);
    if (!probe || !AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"meshTransform",probe)) return nil;
    @try {
        id attached=[self.AxsIslandFolderLiquidNative_backdropLayer valueForKey:@"meshTransform"];
        if (!AxsIslandFolderLiquidNativeAttachedMeshMatches(attached,probe)) return nil;
    } @catch (NSException *exception) { (void)exception; return nil; }
    if (!AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"meshTransform",nil)) return nil;
    self.layer.hidden=YES; // Becomes visible only following a structurally ready host update.

    // No preference IO, registry, Darwin notification or external lifecycle ownership.
    return self;
}
// 0x13270
- (UIColor *)AxsIslandFolderLiquidNative_cc_currentGlassFillColor { return self.glassFillColorOverride ?: [UIColor colorWithWhite:0 alpha:0]; }
// 0x132e8: equal quantized signatures leave the ORIGINAL object in place.
- (void)setGlassFillColorOverride:(UIColor *)color {
    if (![AxsIslandFolderLiquidNative_GlassColorSignature(_glassFillColorOverride) isEqualToString:AxsIslandFolderLiquidNative_GlassColorSignature(color)]) {
        _glassFillColorOverride=color; self.AxsIslandFolderLiquidNative_cachedShellPrepared=NO;
    }
}
// 0x13480
- (void)setAxsIslandFolderLiquidNative_glassShellEnabled:(BOOL)value {
    if (_AxsIslandFolderLiquidNative_glassShellEnabled==value) return;
    _AxsIslandFolderLiquidNative_glassShellEnabled=value; self.AxsIslandFolderLiquidNative_cachedShellPrepared=NO;
}
// 0x134a8: does not short-circuit equal values.
- (void)setAxsIslandFolderLiquidNative_directionalBorderEnabled:(BOOL)value {
    _AxsIslandFolderLiquidNative_directionalBorderEnabled=value; self.AxsIslandFolderLiquidNative_directionalBorderLayer.hidden=!value;
}
// 0x13504: lock-screen scope wins if both bits were written directly.
- (NSInteger)AxsIslandFolderLiquidNative_cc_preferenceScope { return self.AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences ? 1 : self.AxsIslandFolderLiquidNative_usesTabBarPreferences ? 2 : 0; }
// 0x13548 / 0x135b8: mutually exclusive only when switching ON.
- (void)setAxsIslandFolderLiquidNative_usesLockScreenCoverPreferences:(BOOL)value {
    if (_AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences==value) return;
    _AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences=value; if (value) _AxsIslandFolderLiquidNative_usesTabBarPreferences=NO;
    [self AxsIslandFolderLiquidNative_cc_applyBackdropBlurRadius]; [self AxsIslandFolderLiquidNative_cc_applyGlassRefractionStrength];
}
- (void)setAxsIslandFolderLiquidNative_usesTabBarPreferences:(BOOL)value {
    if (_AxsIslandFolderLiquidNative_usesTabBarPreferences==value) return;
    _AxsIslandFolderLiquidNative_usesTabBarPreferences=value; if (value) _AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences=NO;
    [self AxsIslandFolderLiquidNative_cc_applyBackdropBlurRadius]; [self AxsIslandFolderLiquidNative_cc_applyGlassRefractionStrength];
}
// 0x13628
- (void)AxsIslandFolderLiquidNative_cc_applyBackdropBlurRadius {
    double radius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsIslandFolderLiquidNative_GlassBlur(self.AxsIslandFolderLiquidNative_cachedStyle,self.AxsIslandFolderLiquidNative_cc_preferenceScope,self.AxsIslandFolderLiquidNative_configurationNumbers);
    AxsIslandFolderLiquidNative_GlassSetBlur(self.AxsIslandFolderLiquidNative_backdropLayer,@(radius));
}
// 0x13844: only reapply an already enabled cached mesh, no cache-size mutation.
- (void)AxsIslandFolderLiquidNative_cc_applyGlassRefractionStrength {
    if (!self.AxsIslandFolderLiquidNative_cachedMeshEnabled) return;
    CGSize size=self.bounds.size;
    if (!AxsIslandFolderLiquidNative_GlassDimension(size.width) || !AxsIslandFolderLiquidNative_GlassDimension(size.height)) return;
    self.AxsIslandFolderLiquidNative_cachedMeshTransform=AxsIslandFolderLiquidNative_GlassMesh(size,self.AxsIslandFolderLiquidNative_cachedMeshCornerRadius,self.AxsIslandFolderLiquidNative_cc_preferenceScope,
                                     self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsIslandFolderLiquidNative_configurationNumbers);
    if (self.AxsIslandFolderLiquidNative_cachedMeshUsesManualBackdrop)
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_manualBackdropView.layer,@"meshTransform",self.AxsIslandFolderLiquidNative_cachedMeshTransform);
    else AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"meshTransform",self.AxsIslandFolderLiquidNative_cachedMeshTransform);
}
// 0x13e80
- (void)AxsIslandFolderLiquidNative_cc_applyGlassFillAppearance {
    if (!self.AxsIslandFolderLiquidNative_cachedShellPrepared) return;
    self.AxsIslandFolderLiquidNative_foregroundView.image=self.AxsIslandFolderLiquidNative_glassShellEnabled ?
        AxsIslandFolderLiquidNative_GlassFillImage(self.AxsIslandFolderLiquidNative_cachedCornerRadius*2.0,[self AxsIslandFolderLiquidNative_cc_currentGlassFillColor]) : nil;
}
// 0x140a8. The tab-bar/no-strength-override case suppresses only visibility.
- (void)AxsIslandFolderLiquidNative_cc_updateDirectionalLensBorderForBounds:(CGRect)bounds cornerRadius:(double)radius
                                   cornerCurve:(NSString *)curve maskedCorners:(NSUInteger)corners isDark:(BOOL)dark {
    BOOL native=self.AxsIslandFolderLiquidNative_usesTabBarPreferences && !self.refractionStrengthOverride;
    self.AxsIslandFolderLiquidNative_directionalBorderLayer.hidden=!self.AxsIslandFolderLiquidNative_directionalBorderEnabled || native;
    self.AxsIslandFolderLiquidNative_directionalBorderLayer.frame=bounds; self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer.frame=bounds;
    self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer.borderWidth=0.65;
    double width=CGRectGetWidth(bounds),height=CGRectGetHeight(bounds);
    double limit=(width<height ? width : height)*0.5;
    self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer.cornerRadius=fmax(radius<limit ? radius : limit,0.0);
    self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer.cornerCurve=curve ?: kCACornerCurveCircular;
    self.AxsIslandFolderLiquidNative_directionalBorderMaskLayer.maskedCorners=corners;
    double a=dark?0.62:0.82,b=dark?0.34:0.48,c=dark?0.015:0.025;
    UIColor *ca=[UIColor colorWithWhite:1 alpha:a],*cb=[UIColor colorWithWhite:1 alpha:b],*cc=[UIColor colorWithWhite:1 alpha:c];
    self.AxsIslandFolderLiquidNative_directionalBorderLayer.colors=@[(__bridge id)ca.CGColor,(__bridge id)cb.CGColor,(__bridge id)cc.CGColor,
        (__bridge id)cc.CGColor,(__bridge id)cb.CGColor,(__bridge id)ca.CGColor];
}
// 0x144c0..0x16db8, v60@0:8B16{CGRect={CGPoint=dd}{CGSize=dd}}20d52.
// AAPCS64: x0=self, x1=_cmd, w2=BOOL, d0..d3=CGRect, d4=radius.
// Only AxsIslandFolderLiquidNative_GlassSet catches KVC exceptions; all other exceptions propagate.
- (void)AxsIslandFolderLiquidNative_cc_updateNativeOuterRefraction:(BOOL)enabled bounds:(CGRect)bounds radius:(double)radius {
    // 0x14674..0x149d0: dismantle outer layers even if inner never existed.
    if ((enabled&1)==0) {
        [self.AxsIslandFolderLiquidNative_nativeOuterContainer removeFromSuperlayer];
        self.AxsIslandFolderLiquidNative_nativeOuterContainer=nil;
        self.AxsIslandFolderLiquidNative_outerRefractionBackdrop=nil; self.AxsIslandFolderLiquidNative_outerRefractionMask=nil;
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"groupName",nil);
        if (!self.AxsIslandFolderLiquidNative_nativeInnerMaterial) return;
        [self.AxsIslandFolderLiquidNative_contentView.layer insertSublayer:self.AxsIslandFolderLiquidNative_backdropLayer atIndex:0];
        [self.AxsIslandFolderLiquidNative_nativeInnerMaterial removeFromSuperlayer]; self.AxsIslandFolderLiquidNative_nativeInnerMaterial=nil;
        self.AxsIslandFolderLiquidNative_nativeFillExtreme=nil; self.AxsIslandFolderLiquidNative_nativeFillNormal=nil;
        [self.AxsIslandFolderLiquidNative_nativeSourceBackdrop removeFromSuperlayer]; self.AxsIslandFolderLiquidNative_nativeSourceBackdrop=nil;
        [self.AxsIslandFolderLiquidNative_nativeRingShadow removeFromSuperlayer]; self.AxsIslandFolderLiquidNative_nativeRingShadow=nil;
        self.AxsIslandFolderLiquidNative_nativeRingShadowClip=nil;
        [self.AxsIslandFolderLiquidNative_nativeAmbientShadow removeFromSuperlayer]; self.AxsIslandFolderLiquidNative_nativeAmbientShadow=nil;
        self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip=nil;
        [self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation removeFromSuperlayer];
        [self.AxsIslandFolderLiquidNative_nativeEdgeAddition removeFromSuperlayer];
        self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation=nil; self.AxsIslandFolderLiquidNative_nativeEdgeAddition=nil;
        [self.AxsIslandFolderLiquidNative_nativeEdgeDarkening removeFromSuperlayer]; self.AxsIslandFolderLiquidNative_nativeEdgeDarkening=nil;
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkMask=nil; self.AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop=nil;
        self.AxsIslandFolderLiquidNative_nativeEdgeAdditionImage=nil;
        self.layer.shadowOpacity=0.0f; self.layer.shadowPath=NULL;
        self.AxsIslandFolderLiquidNative_contentView.layer.filters=nil;
        [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:self.AxsIslandFolderLiquidNative_cachedStyle];
        return;
    }
    // 0x14520..0x14670 / 0x149d4..0x15c44: one-time native layer tree.
    if (!self.AxsIslandFolderLiquidNative_nativeInnerMaterial) {
        self.AxsIslandFolderLiquidNative_nativeSourceBackdrop=AxsIslandFolderLiquidNative_GlassNativeBackdrop();
        NSString *group=[NSString stringWithFormat:@"AxsIslandFolderLiquidNativeTab-%p",self];
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeSourceBackdrop,@"groupName",group);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeSourceBackdrop,@"scale",@0.5);
        id sourceBlur=AxsIslandFolderLiquidNative_GlassFilter(@"gaussianBlur");
        AxsIslandFolderLiquidNative_GlassSet(sourceBlur,@"inputRadius",@0.0);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeSourceBackdrop,@"filters",sourceBlur ? @[sourceBlur] : @[]);
        [self.AxsIslandFolderLiquidNative_contentView.layer insertSublayer:self.AxsIslandFolderLiquidNative_nativeSourceBackdrop atIndex:0];
        self.AxsIslandFolderLiquidNative_nativeInnerMaterial=[CALayer layer];
        [self.AxsIslandFolderLiquidNative_contentView.layer insertSublayer:self.AxsIslandFolderLiquidNative_nativeInnerMaterial above:self.AxsIslandFolderLiquidNative_nativeSourceBackdrop];
        [self.AxsIslandFolderLiquidNative_nativeInnerMaterial addSublayer:self.AxsIslandFolderLiquidNative_backdropLayer];
        self.AxsIslandFolderLiquidNative_nativeFillExtreme=AxsIslandFolderLiquidNative_GlassNativeBackdrop();
        self.AxsIslandFolderLiquidNative_nativeFillNormal=AxsIslandFolderLiquidNative_GlassNativeBackdrop();
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"groupName",group);
        // Keep the original array literal/fast enumeration (nil is not skipped).
        for (CALayer *fill in @[self.AxsIslandFolderLiquidNative_nativeFillExtreme,self.AxsIslandFolderLiquidNative_nativeFillNormal]) {
            id blur=AxsIslandFolderLiquidNative_GlassFilter(@"gaussianBlur");
            double scale=self.window.screen.scale;
            if (scale==0.0) scale=UIScreen.mainScreen.scale;
            AxsIslandFolderLiquidNative_GlassSet(blur,@"inputRadius",@(8.0/(scale*3.4641016151377544)));
            AxsIslandFolderLiquidNative_GlassSet(blur,@"inputNormalizeEdges",@YES);
            AxsIslandFolderLiquidNative_GlassSet(fill,@"filters",blur ? @[blur] : @[]);
            AxsIslandFolderLiquidNative_GlassSet(fill,@"scale",@0.5); AxsIslandFolderLiquidNative_GlassSet(fill,@"groupName",group);
            [self.AxsIslandFolderLiquidNative_nativeInnerMaterial addSublayer:fill];
        }
        self.AxsIslandFolderLiquidNative_nativeFillExtreme.opacity=0.9f; self.AxsIslandFolderLiquidNative_nativeFillNormal.opacity=0.5f;
        self.AxsIslandFolderLiquidNative_nativeRingShadow=[CALayer layer];
        self.AxsIslandFolderLiquidNative_nativeRingShadow.shadowColor=UIColor.blackColor.CGColor;
        self.AxsIslandFolderLiquidNative_nativeRingShadow.shadowOpacity=0.06f;
        self.AxsIslandFolderLiquidNative_nativeRingShadow.shadowRadius=5.0;
        self.AxsIslandFolderLiquidNative_nativeRingShadow.shadowOffset=CGSizeMake(0.0,8.0);
        self.AxsIslandFolderLiquidNative_nativeRingShadowClip=[CAShapeLayer layer];
        self.AxsIslandFolderLiquidNative_nativeRingShadowClip.fillColor=UIColor.whiteColor.CGColor;
        self.AxsIslandFolderLiquidNative_nativeRingShadow.mask=self.AxsIslandFolderLiquidNative_nativeRingShadowClip;
        [self.AxsIslandFolderLiquidNative_foregroundView.layer addSublayer:self.AxsIslandFolderLiquidNative_nativeRingShadow];
        self.AxsIslandFolderLiquidNative_nativeAmbientShadow=[CALayer layer];
        self.AxsIslandFolderLiquidNative_nativeAmbientShadow.shadowColor=UIColor.blackColor.CGColor;
        self.AxsIslandFolderLiquidNative_nativeAmbientShadow.shadowOpacity=0.04f;
        self.AxsIslandFolderLiquidNative_nativeAmbientShadow.shadowRadius=4.0;
        self.AxsIslandFolderLiquidNative_nativeAmbientShadow.shadowOffset=CGSizeMake(0.0,8.0);
        self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip=[CAShapeLayer layer];
        self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip.fillColor=UIColor.whiteColor.CGColor;
        self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip.fillRule=kCAFillRuleEvenOdd;
        self.AxsIslandFolderLiquidNative_nativeAmbientShadow.mask=self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip;
        [self.AxsIslandFolderLiquidNative_foregroundView.layer addSublayer:self.AxsIslandFolderLiquidNative_nativeAmbientShadow];
        // 0x152c8..0x152d0: CMN #1 means token != -1, NOT token != 1.
        // 0x16dac calls the once thunk and branches back to 0x152d4.
        if (AxsIslandFolderLiquidNative_AssetsOnce!=(dispatch_once_t)-1)
            AxsIslandFolderLiquidNative_GlassPrepareNativeRefractionAssets();
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkening=[CALayer layer];
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop=AxsIslandFolderLiquidNative_GlassNativeBackdrop();
        id darkBlur=AxsIslandFolderLiquidNative_GlassFilter(@"gaussianBlur");
        AxsIslandFolderLiquidNative_GlassSet(darkBlur,@"inputRadius",@0);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop,@"filters",darkBlur ? @[darkBlur] : @[]);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop,@"scale",@1.0);
        [self.AxsIslandFolderLiquidNative_nativeEdgeDarkening addSublayer:self.AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop];
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkMask=[CALayer layer];
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkMask.contents=(__bridge id)AxsIslandFolderLiquidNative_EdgeDarkeningImage.CGImage;
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkMask.contentsScale=3.0;
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkMask.contentsCenter=CGRectMake(0.171875,0.0,0.65625,1.0);
        self.AxsIslandFolderLiquidNative_nativeEdgeDarkening.mask=self.AxsIslandFolderLiquidNative_nativeEdgeDarkMask;
        id curves=AxsIslandFolderLiquidNative_GlassFilter(@"curves");
        NSArray *curveValues=@[@0,@0.03333333333333333,@0.26666666666666666,@0.7];
        for (NSString *channel in @[@"inputRedValues",@"inputGreenValues",@"inputBlueValues"])
            AxsIslandFolderLiquidNative_GlassSet(curves,channel,curveValues);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeEdgeDarkening,@"filters",curves ? @[curves] : @[]);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeEdgeDarkening,@"scale",@1.0);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeEdgeDarkening,@"allowsInPlaceFiltering",@NO);
        [self.AxsIslandFolderLiquidNative_foregroundView.layer addSublayer:self.AxsIslandFolderLiquidNative_nativeEdgeDarkening];
        self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation=[CALayer layer]; self.AxsIslandFolderLiquidNative_nativeEdgeAddition=[CALayer layer];
        self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation.backgroundColor=UIColor.blackColor.CGColor;
        self.AxsIslandFolderLiquidNative_nativeEdgeAdditionImage=AxsIslandFolderLiquidNative_GlassNativeBackdrop();
        id additionBlur=AxsIslandFolderLiquidNative_GlassFilter(@"gaussianBlur");
        AxsIslandFolderLiquidNative_GlassSet(additionBlur,@"inputRadius",@0);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeEdgeAdditionImage,@"filters",additionBlur ? @[additionBlur] : @[]);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_nativeEdgeAdditionImage,@"scale",@1.0);
        [self.AxsIslandFolderLiquidNative_nativeEdgeAddition addSublayer:self.AxsIslandFolderLiquidNative_nativeEdgeAdditionImage];
        CALayer *attenuationMask=[CALayer layer],*additionMask=[CALayer layer];
        attenuationMask.contents=(__bridge id)AxsIslandFolderLiquidNative_EdgeAttenuationImage.CGImage;
        self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation.mask=attenuationMask;
        additionMask.contents=(__bridge id)AxsIslandFolderLiquidNative_EdgeAdditionImage.CGImage;
        self.AxsIslandFolderLiquidNative_nativeEdgeAddition.mask=additionMask;
        id matrix=AxsIslandFolderLiquidNative_GlassFilter(@"colorMatrix");
        const float values[20]={1,0,0,0,0.25,0,1,0,0,0.25,0,0,1,0,0.25,0,0,0,1,0};
        AxsIslandFolderLiquidNative_GlassSet(matrix,@"inputColorMatrix",[NSValue valueWithBytes:values
            objCType:"{CAColorMatrix=ffffffffffffffffffff}"]);
        self.AxsIslandFolderLiquidNative_nativeEdgeAddition.filters=matrix ? @[matrix] : @[];
        for (CALayer *edge in @[self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation,self.AxsIslandFolderLiquidNative_nativeEdgeAddition]) {
            edge.mask.contentsScale=3.0;
            edge.mask.contentsCenter=CGRectMake(0.171875,0.0,0.65625,1.0);
            [self.AxsIslandFolderLiquidNative_foregroundView.layer addSublayer:edge];
        }
        [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:self.AxsIslandFolderLiquidNative_cachedStyle];
    }
    // 0x15c48..0x15dd8: always update these frames and extreme blend mode,
    // even when the later size/radius/scale cache permits an early return.
    self.AxsIslandFolderLiquidNative_nativeInnerMaterial.frame=bounds; self.AxsIslandFolderLiquidNative_nativeSourceBackdrop.frame=bounds;
    self.AxsIslandFolderLiquidNative_nativeFillExtreme.frame=bounds; self.AxsIslandFolderLiquidNative_nativeFillNormal.frame=bounds;
    BOOL dark=self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    self.AxsIslandFolderLiquidNative_nativeFillExtreme.compositingFilter=dark ? @"darkenBlendMode" : @"lightenBlendMode";
    double scale=self.window.screen.scale;
    if (scale==0.0) scale=UIScreen.mainScreen.scale;
    BOOL hadOuter=self.AxsIslandFolderLiquidNative_outerRefractionBackdrop!=nil;
    BOOL refreshFilters=!hadOuter;
    if (hadOuter) refreshFilters=(self.AxsIslandFolderLiquidNative_outerRefractionIsDark!=dark);
    else {
        // 0x15e14..0x160e8: only this failed allocation exits early.
        self.AxsIslandFolderLiquidNative_outerRefractionBackdrop=AxsIslandFolderLiquidNative_GlassNativeBackdrop();
        if (!self.AxsIslandFolderLiquidNative_outerRefractionBackdrop) return;
        self.AxsIslandFolderLiquidNative_nativeOuterContainer=[CALayer layer]; self.AxsIslandFolderLiquidNative_outerRefractionMask=[CALayer layer];
        self.AxsIslandFolderLiquidNative_nativeOuterContainer.mask=self.AxsIslandFolderLiquidNative_outerRefractionMask;
        [self.AxsIslandFolderLiquidNative_nativeOuterContainer addSublayer:self.AxsIslandFolderLiquidNative_outerRefractionBackdrop];
        NSString *group=[NSString stringWithFormat:@"AxsIslandFolderLiquidNativeTab-%p",self];
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"groupName",group);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_outerRefractionBackdrop,@"groupName",group);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_outerRefractionBackdrop,@"scale",@0.5);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_outerRefractionBackdrop,@"marginWidth",@20.0);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_outerRefractionBackdrop,@"ignoresScreenClip",@YES);
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_outerRefractionBackdrop,@"allowsInPlaceFiltering",@NO);
        [self.AxsIslandFolderLiquidNative_contentView.layer insertSublayer:self.AxsIslandFolderLiquidNative_nativeOuterContainer above:self.AxsIslandFolderLiquidNative_nativeInnerMaterial];
    }
    if (refreshFilters) { // 0x160ec..0x161c8
        id blur=AxsIslandFolderLiquidNative_GlassFilter(@"gaussianBlur");
        AxsIslandFolderLiquidNative_GlassSet(blur,@"inputRadius",@(5.0/(scale*3.4641016151377544)));
        NSMutableArray *filters=[NSMutableArray array];
        if (blur) [filters addObject:blur];
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_outerRefractionBackdrop,@"filters",filters);
        self.AxsIslandFolderLiquidNative_outerRefractionIsDark=dark;
    }
    // 0x161cc..0x16214: size is exact; radius tolerance is STRICT < .01.
    if (hadOuter) {
        CGSize previous=self.AxsIslandFolderLiquidNative_outerRefractionSize;
        if (bounds.size.width==previous.width && bounds.size.height==previous.height &&
            fabs(radius-self.AxsIslandFolderLiquidNative_outerRefractionRadius)<0.01 && scale==self.AxsIslandFolderLiquidNative_outerRefractionScale)
            return;
    }
    // 0x16218..0x1663c: retain the original nonzero CGRect origins.
    self.AxsIslandFolderLiquidNative_nativeOuterContainer.frame=bounds;
    self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsIslandFolderLiquidNative_nativeEdgeAddition.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsIslandFolderLiquidNative_nativeEdgeAdditionImage.frame=self.AxsIslandFolderLiquidNative_nativeEdgeAddition.bounds;
    self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation.mask.frame=self.AxsIslandFolderLiquidNative_nativeEdgeAttenuation.bounds;
    self.AxsIslandFolderLiquidNative_nativeEdgeAddition.mask.frame=self.AxsIslandFolderLiquidNative_nativeEdgeAddition.bounds;
    self.AxsIslandFolderLiquidNative_nativeEdgeDarkening.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsIslandFolderLiquidNative_nativeEdgeDarkMask.frame=self.AxsIslandFolderLiquidNative_nativeEdgeDarkening.bounds;
    self.AxsIslandFolderLiquidNative_nativeEdgeDarkBackdrop.frame=self.AxsIslandFolderLiquidNative_nativeEdgeDarkening.bounds;
    self.AxsIslandFolderLiquidNative_outerRefractionBackdrop.frame=CGRectInset(bounds,-20.0,-20.0);
    self.AxsIslandFolderLiquidNative_outerRefractionMask.frame=bounds; self.AxsIslandFolderLiquidNative_outerRefractionMask.contentsScale=scale;
    { // 0x16640..0x167f8: allocation failure writes nil contents, then continues.
        UIImage *mask=AxsIslandFolderLiquidNative_GlassNativeOuterMask(bounds.size,radius,scale);
        self.AxsIslandFolderLiquidNative_outerRefractionMask.contents=(__bridge id)mask.CGImage;
    }
    // 0x167fc..0x1697c: shared rounded path, ring stroke cap/join both round.
    UIBezierPath *rounded=[UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:radius];
    self.AxsIslandFolderLiquidNative_nativeRingShadow.frame=bounds; self.AxsIslandFolderLiquidNative_nativeRingShadowClip.frame=bounds;
    self.AxsIslandFolderLiquidNative_nativeRingShadowClip.path=rounded.CGPath;
    CGPathRef stroke=CGPathCreateCopyByStrokingPath(rounded.CGPath,NULL,4.0,
        kCGLineCapRound,kCGLineJoinRound,0.0);
    self.AxsIslandFolderLiquidNative_nativeRingShadow.shadowPath=stroke;
    CGPathRelease(stroke);
    self.AxsIslandFolderLiquidNative_nativeAmbientShadow.frame=bounds; self.AxsIslandFolderLiquidNative_nativeAmbientShadow.shadowPath=rounded.CGPath;
    // 0x16980..0x16a98: even-odd ambient mask is rect minus rounded inset.
    self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip.frame=CGRectInset(bounds,-24.0,-24.0);
    UIBezierPath *ambient=[UIBezierPath bezierPathWithRect:self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip.bounds];
    [ambient appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectOffset(bounds,24.0,24.0)
        cornerRadius:radius]];
    self.AxsIslandFolderLiquidNative_nativeAmbientShadowClip.path=ambient.CGPath;
    // 0x16a9c..0x16d24: hold the receiver across factory invocation; do not
    // catch exceptions, substitute a mesh, or skip the nil mesh KVC write.
    CALayer *outer=self.AxsIslandFolderLiquidNative_outerRefractionBackdrop;
    id mesh=AxsIslandFolderLiquidNative_GlassNativeOuterMesh(bounds.size,radius);
    AxsIslandFolderLiquidNative_GlassSet(outer,@"meshTransform",mesh);
    self.AxsIslandFolderLiquidNative_outerRefractionSize=bounds.size; self.AxsIslandFolderLiquidNative_outerRefractionRadius=radius;
    self.AxsIslandFolderLiquidNative_outerRefractionScale=scale;
}

// 0x17040. Original class has NO layoutSubviews implementation.
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    if (self.AxsIslandFolderLiquidNative_usesTabBarPreferences && self.AxsIslandFolderLiquidNative_backdropLayer &&
        previous.userInterfaceStyle!=self.traitCollection.userInterfaceStyle &&
        self.bounds.size.width>1.0 && self.bounds.size.height>1.0)
        [self AxsIslandFolderLiquidNative_updateForHostView:self preferredStyle:self.AxsIslandFolderLiquidNative_cachedStyle];
}
// 0x17168 / 0x171f0. nil-to-nil still enters: messaging nil isEqual: returns NO.
- (void)setBlurRadiusOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_blurRadiusOverride isEqual:value]) return;
    _blurRadiusOverride=value; [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:self.AxsIslandFolderLiquidNative_cachedStyle];
}
- (void)setBackdropColorMatrixOverride:(NSArray *)value {
    if (value && (![value isKindOfClass:NSArray.class] || value.count!=20)) return;
    for (id number in value) if (![number isKindOfClass:NSNumber.class] || !isfinite([number doubleValue])) return;
    if ([_backdropColorMatrixOverride isEqual:value]) return;
    _backdropColorMatrixOverride=[value copy]; [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:self.AxsIslandFolderLiquidNative_cachedStyle];
}
// 0x17280 / 0x17310. Do not invent immediate mesh regeneration here.
- (void)setRefractionHeightOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionHeightOverride isEqual:value]) return;
    _refractionHeightOverride=value; self.AxsIslandFolderLiquidNative_cachedMeshSize=CGSizeZero; if (!self.AxsIslandFolderLiquidNative_apertureOriginalSemantics) self.layer.hidden=YES; [self setNeedsLayout];
}
- (void)setRefractionStrengthOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionStrengthOverride isEqual:value]) return;
    _refractionStrengthOverride=value; self.AxsIslandFolderLiquidNative_cachedMeshSize=CGSizeZero; if (!self.AxsIslandFolderLiquidNative_apertureOriginalSemantics) self.layer.hidden=YES; [self setNeedsLayout];
}
// 0x173a0. Original raw double tables: 0x6da90/0x6db30/0x6dbd0.
- (void)AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:(NSInteger)style {
    _AxsIslandFolderLiquidNative_filtersConfigured=NO;
    static const double darkMatrix[20]={1.23622,-0.2146564,-0.0215636,0,0.125,-0.0637731,1.0854616,-0.0216885,0,0.125,-0.0638473,-0.2144927,1.27834,0,0.125,0,0,0,1,0};
    static const double lightMatrix[20]={0.8630544,-0.3262024,-0.032852,0,0.52,-0.0969405,0.6338847,-0.0329442,0,0.52,-0.0969953,-0.3260815,0.9270768,0,0.52,0,0,0,1,0};
    static const double normalMatrix[20]={1.420862,-0.382345,-0.038517,0,0,-0.113621,1.152207,-0.038586,0,0,-0.11369,-0.382207,1.495897,0,0,0,0,0,1,0};
    id gaussian=AxsIslandFolderLiquidNative_GlassFilter(@"gaussianBlur"); if (!gaussian) return;
    NSNumber *override=self.blurRadiusOverride;
    AxsIslandFolderLiquidNative_GlassSet(gaussian,@"inputRadius",override ?: @(AxsIslandFolderLiquidNative_GlassBlur(style,self.AxsIslandFolderLiquidNative_cc_preferenceScope,self.AxsIslandFolderLiquidNative_configurationNumbers)));
    if (self.backdropColorMatrixOverride.count==20) AxsIslandFolderLiquidNative_GlassSet(gaussian,@"inputNormalizeEdges",@YES);
    NSMutableArray *filters=[NSMutableArray array];
    BOOL native=self.AxsIslandFolderLiquidNative_usesTabBarPreferences && !self.refractionStrengthOverride && self.backdropColorMatrixOverride.count!=20;
    if (style==0 || self.backdropColorMatrixOverride.count==20 || native) {
        id matrix=AxsIslandFolderLiquidNative_GlassFilter(@"colorMatrix");
        if (matrix) {
            BOOL dark=self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
            const double *defaults=native ? (dark?darkMatrix:lightMatrix) : normalMatrix;
            float values[20];
            for (NSUInteger i=0;i<20;i++)
                values[i]=(float)(self.backdropColorMatrixOverride.count==20 ?
                    [self.backdropColorMatrixOverride[i] doubleValue] : defaults[i]);
            NSValue *value=[NSValue valueWithBytes:values objCType:"{CAColorMatrix=ffffffffffffffffffff}"];
            AxsIslandFolderLiquidNative_GlassSet(matrix,@"inputColorMatrix",value); AxsIslandFolderLiquidNative_GlassSet(matrix,@"inputBackdropAware",@YES);
            if (native && self.AxsIslandFolderLiquidNative_nativeInnerMaterial) {
                AxsIslandFolderLiquidNative_GlassPrepareLUT(); id lut=dark?AxsIslandFolderLiquidNative_DarkLUT:AxsIslandFolderLiquidNative_LightLUT;
                self.AxsIslandFolderLiquidNative_contentView.layer.filters=lut ? @[lut,matrix] : @[matrix];
            } else {
                self.AxsIslandFolderLiquidNative_contentView.layer.filters=nil; [filters addObject:matrix];
            }
        }
    }
    if (self.backdropColorMatrixOverride.count==20) [filters insertObject:gaussian atIndex:0];
    else [filters addObject:gaussian];
    _AxsIslandFolderLiquidNative_filtersConfigured=AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"filters",filters);
    NSNumber *scale=self.backdropColorMatrixOverride.count==20 ? @0.25 :
        !self.AxsIslandFolderLiquidNative_usesTabBarPreferences ? @0.4 : self.refractionStrengthOverride ? @1.0 : @0.5;
    _AxsIslandFolderLiquidNative_filtersConfigured=AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"scale",scale) && _AxsIslandFolderLiquidNative_filtersConfigured;
    if (self.backdropColorMatrixOverride.count==20)
        AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"groupName",[NSString stringWithFormat:@"AxsIslandFolderLiquidNativeSelection-%p",self]);
    self.AxsIslandFolderLiquidNative_backdropLayer.rasterizationScale=1.0;
}
// 0x17a6c / 0x17a74: real dynamic dispatch, not C forwarding aliases.
- (void)AxsIslandFolderLiquidNative_updateForHostView:(UIView *)host { [self AxsIslandFolderLiquidNative_updateForHostView:host preferredStyle:0]; }
- (void)AxsIslandFolderLiquidNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style {
    [self AxsIslandFolderLiquidNative_updateForHostView:host preferredStyle:style sourceView:nil];
}
// 0x17a7c. Full IMP control flow; original native callee 0x144c0 is recovered above.
- (void)AxsIslandFolderLiquidNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style sourceView:(UIView *)source {
    if (!host || source) return;
    BOOL dark=host.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    double radius=fmax(host.layer.cornerRadius,0.0);
    double width=CGRectGetWidth(self.bounds),height=CGRectGetHeight(self.bounds);
    double limit=(width<height ? width : height)*0.5; // fcsel mi, not fminnm
    radius=radius<limit ? radius : limit;
    CALayer *backdrop=self.AxsIslandFolderLiquidNative_backdropLayer; Class backdropClass=NSClassFromString(@"CABackdropLayer");
    BOOL available=backdrop && backdropClass && [backdrop isKindOfClass:backdropClass];
    if (!available && !self.AxsIslandFolderLiquidNative_loggedBackdropUnavailable) self.AxsIslandFolderLiquidNative_loggedBackdropUnavailable=YES;
    CGRect bounds=self.bounds; CGSize size=bounds.size;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
    self.AxsIslandFolderLiquidNative_contentView.frame=bounds; self.AxsIslandFolderLiquidNative_contentView.layer.cornerRadius=radius;
    self.AxsIslandFolderLiquidNative_contentView.layer.maskedCorners=host.layer.maskedCorners;
    self.AxsIslandFolderLiquidNative_contentView.layer.cornerCurve=self.AxsIslandFolderLiquidNative_usesTabBarPreferences ? kCACornerCurveCircular :
        host.layer.cornerCurve ?: kCACornerCurveCircular;
    // Integration adaptation of 0x17d94: maintain only our corner animation copies.
    // Source timing/delegate and cancelled/replaced keys must not restart native work.
    CALayer *from=host.layer,*to=self.AxsIslandFolderLiquidNative_contentView.layer;
    if (self.AxsIslandFolderLiquidNative_apertureOriginalSemantics) {
        // Original 0x17d94: System Aperture owns ordinary CA animation keys,
        // not NativeOverlay's associated token map. Copy only a missing radius
        // animation under its original key, without restarting it each layout.
        if (from && to) for (NSString *key in from.animationKeys) {
            if ([to animationForKey:key]) continue;
            CAAnimation *animation=[from animationForKey:key];
            NSString *path=[animation isKindOfClass:CAPropertyAnimation.class] ?
                ((CAPropertyAnimation *)animation).keyPath : nil;
            if ([key rangeOfString:@"cornerRadius"].location!=NSNotFound ||
                [path isEqualToString:@"cornerRadius"])
                [to addAnimation:[animation copy] forKey:key];
        }
    } else {
    // Keep the frozen token-based behavior for every non-Aperture instance.
    NSString *prefix=@"AxsIslandFolderLiquidNative.cornerRadius.";
    NSMutableSet *wanted=[NSMutableSet set];
    NSMutableDictionary *sourceTokens=objc_getAssociatedObject(from,&AxsIslandFolderLiquidNativeAnimationTokenMapKey);
    if (![sourceTokens isKindOfClass:NSMutableDictionary.class]) sourceTokens=[NSMutableDictionary dictionary];
    NSMutableDictionary *targetTokens=objc_getAssociatedObject(to,&AxsIslandFolderLiquidNativeAnimationTokenMapKey);
    if (![targetTokens isKindOfClass:NSMutableDictionary.class]) targetTokens=[NSMutableDictionary dictionary];
    objc_setAssociatedObject(to,&AxsIslandFolderLiquidNativeAnimationTokenMapKey,targetTokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSString *key in from.animationKeys) {
        if (![key hasPrefix:prefix]) continue;
        CAAnimation *animation=[from animationForKey:key];
        if (![animation isKindOfClass:CAPropertyAnimation.class] ||
            ![((CAPropertyAnimation *)animation).keyPath isEqualToString:@"cornerRadius"]) continue;
        id token=sourceTokens[key];
        if (!token) continue;
        [wanted addObject:key];
        CAAnimation *previous=[to animationForKey:key];
        id previousToken=targetTokens[key];
        if (previous && [token isEqual:previousToken]) continue;
        CAAnimation *copy=[animation copy]; copy.delegate=nil;
        if (animation.beginTime!=0) copy.beginTime=[to convertTime:animation.beginTime fromLayer:from];
        [to addAnimation:copy forKey:key]; targetTokens[key]=token;
    }
    for (NSString *key in to.animationKeys) if ([key hasPrefix:prefix] && ![wanted containsObject:key]) {
        [to removeAnimationForKey:key]; [targetTokens removeObjectForKey:key];
    }
    }
    self.AxsIslandFolderLiquidNative_backdropLayer.frame=bounds; self.AxsIslandFolderLiquidNative_foregroundView.frame=bounds;
    NSString *curve=host.layer.cornerCurve ?: kCACornerCurveCircular;
    [self AxsIslandFolderLiquidNative_cc_updateDirectionalLensBorderForBounds:bounds cornerRadius:radius cornerCurve:curve
                                    maskedCorners:host.layer.maskedCorners isDark:dark];
    BOOL manual=source!=nil;
    self.AxsIslandFolderLiquidNative_manualBackdropView.hidden=!manual; self.AxsIslandFolderLiquidNative_backdropLayer.hidden=manual || !available;
    // Manual sources deliberately unsupported: public facade always supplies nil.
    double blurRadius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsIslandFolderLiquidNative_GlassBlur(style,self.AxsIslandFolderLiquidNative_cc_preferenceScope,self.AxsIslandFolderLiquidNative_configurationNumbers);
    if (!manual) {
        if (self.AxsIslandFolderLiquidNative_cachedStyle!=style || (self.AxsIslandFolderLiquidNative_usesTabBarPreferences && self.AxsIslandFolderLiquidNative_cachedIsDark!=dark))
            [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:style];
        else AxsIslandFolderLiquidNative_GlassSetBlur(self.AxsIslandFolderLiquidNative_backdropLayer,@(blurRadius));
    }
    BOOL shellChanged=!self.AxsIslandFolderLiquidNative_cachedShellPrepared || fabs(self.AxsIslandFolderLiquidNative_cachedCornerRadius-radius)>0.5 ||
        self.AxsIslandFolderLiquidNative_cachedIsDark!=dark || self.AxsIslandFolderLiquidNative_cachedStyle!=style || self.AxsIslandFolderLiquidNative_cachedUsesManualBackdrop!=manual ||
        self.AxsIslandFolderLiquidNative_cachedShellEnabled!=self.AxsIslandFolderLiquidNative_glassShellEnabled ||
        ![self.AxsIslandFolderLiquidNative_cachedFillColorSignature isEqualToString:AxsIslandFolderLiquidNative_GlassColorSignature([self AxsIslandFolderLiquidNative_cc_currentGlassFillColor])];
    if (shellChanged) {
        self.AxsIslandFolderLiquidNative_cachedShellPrepared=YES; self.AxsIslandFolderLiquidNative_cachedCornerRadius=radius; self.AxsIslandFolderLiquidNative_cachedIsDark=dark;
        self.AxsIslandFolderLiquidNative_cachedStyle=style; self.AxsIslandFolderLiquidNative_cachedUsesManualBackdrop=manual; self.AxsIslandFolderLiquidNative_cachedShellEnabled=self.AxsIslandFolderLiquidNative_glassShellEnabled;
        self.AxsIslandFolderLiquidNative_cachedFillColorSignature=AxsIslandFolderLiquidNative_GlassColorSignature([self AxsIslandFolderLiquidNative_cc_currentGlassFillColor]);
        UIColor *color=[self AxsIslandFolderLiquidNative_cc_currentGlassFillColor];
        self.AxsIslandFolderLiquidNative_foregroundView.image=self.AxsIslandFolderLiquidNative_glassShellEnabled ? AxsIslandFolderLiquidNative_GlassFillImage(radius+radius,color) : nil;
    }
    self.AxsIslandFolderLiquidNative_foregroundView.alpha=manual ? 0.34 : available ? 1.0 : style==1 ? 0.18 : 0.32;
    BOOL dimensions=size.width>1.0 && size.height>1.0; // csel le excludes unordered here
    BOOL native=self.AxsIslandFolderLiquidNative_usesTabBarPreferences && self.AxsIslandFolderLiquidNative_meshEnabled && !self.refractionStrengthOverride && !manual && dimensions;
    // Recovered native IMP is implemented here; public main-scope facade leaves it disabled.
    [self AxsIslandFolderLiquidNative_cc_updateNativeOuterRefraction:native bounds:bounds radius:radius];
    BOOL enabled=self.AxsIslandFolderLiquidNative_meshEnabled && dimensions;
    CGSize cached=self.AxsIslandFolderLiquidNative_cachedMeshSize;
    BOOL meshChanged=self.AxsIslandFolderLiquidNative_cachedMeshEnabled!=enabled || cached.width!=size.width || cached.height!=size.height ||
        fabs(self.AxsIslandFolderLiquidNative_cachedMeshCornerRadius-radius)>0.5 || self.AxsIslandFolderLiquidNative_cachedMeshUsesManualBackdrop!=manual;
    if (!enabled) {
        if (self.AxsIslandFolderLiquidNative_cachedMeshEnabled || self.AxsIslandFolderLiquidNative_cachedMeshTransform) {
            CALayer *old=self.AxsIslandFolderLiquidNative_cachedMeshUsesManualBackdrop ? self.AxsIslandFolderLiquidNative_manualBackdropView.layer : self.AxsIslandFolderLiquidNative_backdropLayer;
            AxsIslandFolderLiquidNative_GlassSet(old,@"meshTransform",nil);
        }
        self.AxsIslandFolderLiquidNative_cachedMeshTransform=nil; self.AxsIslandFolderLiquidNative_cachedMeshEnabled=NO;
        self.AxsIslandFolderLiquidNative_cachedMeshSize=size; self.AxsIslandFolderLiquidNative_cachedMeshCornerRadius=radius; self.AxsIslandFolderLiquidNative_cachedMeshUsesManualBackdrop=manual;
    } else if (meshChanged) {
        self.AxsIslandFolderLiquidNative_cachedMeshTransform=AxsIslandFolderLiquidNative_GlassMesh(size,radius,self.AxsIslandFolderLiquidNative_cc_preferenceScope,
            self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsIslandFolderLiquidNative_configurationNumbers);
        self.AxsIslandFolderLiquidNative_cachedMeshEnabled=YES; self.AxsIslandFolderLiquidNative_cachedMeshSize=size;
        self.AxsIslandFolderLiquidNative_cachedMeshCornerRadius=radius; self.AxsIslandFolderLiquidNative_cachedMeshUsesManualBackdrop=manual;
        if (!self.AxsIslandFolderLiquidNative_cachedMeshTransform) {
            if (!self.AxsIslandFolderLiquidNative_loggedMeshUnavailable) self.AxsIslandFolderLiquidNative_loggedMeshUnavailable=YES;
        } else {
            BOOL applied=NO;
            if (manual) applied=AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_manualBackdropView.layer,@"meshTransform",self.AxsIslandFolderLiquidNative_cachedMeshTransform);
            else if (available) applied=AxsIslandFolderLiquidNative_GlassSet(self.AxsIslandFolderLiquidNative_backdropLayer,@"meshTransform",self.AxsIslandFolderLiquidNative_cachedMeshTransform);
            if (!applied && !self.AxsIslandFolderLiquidNative_loggedMeshApplyFailed) self.AxsIslandFolderLiquidNative_loggedMeshApplyFailed=YES;
        }
    }
    } @finally { [CATransaction commit]; }
}

- (NSDictionary *)AxsIslandFolderLiquidNative_configurationNumbers { return _AxsIslandFolderLiquidNative_configurationNumbers; }
- (void)setAxsIslandFolderLiquidNative_configurationNumbers:(NSDictionary *)value {
    if (value && ![value isKindOfClass:NSDictionary.class]) return;
    NSMutableDictionary *clean=[NSMutableDictionary dictionary];
    for (NSString *key in @[@"blurRadius",@"refractionStrength",@"refractionEdgeDistance",@"refractionOuterEdgeDistance",@"meshCornerResolution"]) {
        id number=value[key];
        if ([number isKindOfClass:NSNumber.class] && isfinite([number doubleValue])) clean[key]=number;
    }
    _AxsIslandFolderLiquidNative_configurationNumbers=[clean copy];
    self.AxsIslandFolderLiquidNative_cachedMeshSize=CGSizeZero;
    if (!self.AxsIslandFolderLiquidNative_apertureOriginalSemantics) self.layer.hidden=YES;
    [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:self.AxsIslandFolderLiquidNative_cachedStyle];
}
- (BOOL)axs_homeBackdropUpdateApertureForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread] || !host || (style != 0 && style != 1)) return NO;
    CGSize size = self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width <= 1.0 ||
        size.height <= 1.0 || !isfinite(host.layer.cornerRadius) ||
        !isfinite(self.bounds.origin.x) || !isfinite(self.bounds.origin.y)) return NO;
    self.AxsIslandFolderLiquidNative_usesTabBarPreferences = NO;
    self.AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences = NO;
    BOOL valid = YES;
    [CATransaction begin];
    @try {
        if (!self->_AxsIslandFolderLiquidNative_filtersConfigured)
            [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:style];
        [self AxsIslandFolderLiquidNative_updateForHostView:host
            preferredStyle:style sourceView:nil];
        if (valid) {
            // Original Aperture path hides only this private foreground surface.
            self.AxsIslandFolderLiquidNative_foregroundView.hidden = YES;
            self.AxsIslandFolderLiquidNative_foregroundView.alpha = 0.0;
        }
    } @catch (__unused NSException *exception) {
        valid = NO;
    } @finally {
        [CATransaction commit];
    }
    return valid;
}

- (BOOL)axs_homeBackdropNativeReady {
    if (![NSThread isMainThread] || !_AxsIslandFolderLiquidNative_filtersConfigured ||
        !self.AxsIslandFolderLiquidNative_cachedShellPrepared || !self.AxsIslandFolderLiquidNative_cachedMeshEnabled ||
        self.AxsIslandFolderLiquidNative_usesTabBarPreferences || self.AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences ||
        self.AxsIslandFolderLiquidNative_cachedUsesManualBackdrop || !self.AxsIslandFolderLiquidNative_cachedMeshTransform) return NO;
    CGSize size=self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !CGSizeEqualToSize(size,self.AxsIslandFolderLiquidNative_cachedMeshSize)) return NO;
    if (self.AxsIslandFolderLiquidNative_contentView.layer.superlayer!=self.layer ||
        self.AxsIslandFolderLiquidNative_backdropLayer.superlayer!=self.AxsIslandFolderLiquidNative_contentView.layer ||
        ![self.AxsIslandFolderLiquidNative_backdropLayer isKindOfClass:NSClassFromString(@"CABackdropLayer")]) return NO;
    double blur=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue :
        AxsIslandFolderLiquidNative_GlassBlur(self.AxsIslandFolderLiquidNative_cachedStyle,0,self.AxsIslandFolderLiquidNative_configurationNumbers);
    if (!AxsIslandFolderLiquidNativeFilterStructure(self.AxsIslandFolderLiquidNative_backdropLayer,self.AxsIslandFolderLiquidNative_cachedStyle==0 || self.backdropColorMatrixOverride.count==20,blur)) return NO;
    @try {
        id mesh=[self.AxsIslandFolderLiquidNative_backdropLayer valueForKey:@"meshTransform"];
        return AxsIslandFolderLiquidNativeAttachedMeshMatches(mesh,self.AxsIslandFolderLiquidNative_cachedMeshTransform);
    } @catch (NSException *exception) { (void)exception; return NO; }
}
- (void)axs_homeBackdropUpdateForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread]) return;
    self.layer.hidden=YES;
    CGSize size=self.bounds.size;
    if (!host || !isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !isfinite(host.layer.cornerRadius) || !isfinite(self.bounds.origin.x) || !isfinite(self.bounds.origin.y) ||
        (style!=0 && style!=1)) { _AxsIslandFolderLiquidNative_filtersConfigured=NO; return; }
    self.AxsIslandFolderLiquidNative_usesTabBarPreferences=NO; self.AxsIslandFolderLiquidNative_usesLockScreenCoverPreferences=NO;
    @try {
        if (!_AxsIslandFolderLiquidNative_filtersConfigured) [self AxsIslandFolderLiquidNative_cc_installBackdropFiltersForStyle:style];
        [self AxsIslandFolderLiquidNative_updateForHostView:host preferredStyle:style sourceView:nil];
        self.layer.hidden=![self axs_homeBackdropNativeReady];
    } @catch (NSException *exception) { (void)exception; _AxsIslandFolderLiquidNative_filtersConfigured=NO; self.layer.hidden=YES; }
}

// Used only by explicit non-Dock route owners after an update readback failed.
// Cached geometry can still match after UIKit/CA has reset the live filter/mesh.
// Reinstall once in the same transaction; never enqueue retries or relax readiness.
- (BOOL)axs_homeBackdropRebuildForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread] || !host || (style!=0 && style!=1)) return NO;
    _AxsIslandFolderLiquidNative_filtersConfigured=NO;
    self.AxsIslandFolderLiquidNative_cachedMeshSize=CGSizeZero;
    self.AxsIslandFolderLiquidNative_cachedShellPrepared=NO;
    [self axs_homeBackdropUpdateForHost:host style:style];
    return [self axs_homeBackdropNativeReady];
}

// ARC emits original .cxx_destruct (0x19658) for the 31 strong ivars, in reverse declaration order.
@end
