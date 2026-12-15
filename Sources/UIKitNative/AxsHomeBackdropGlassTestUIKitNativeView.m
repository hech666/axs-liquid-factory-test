// Offline instruction recovery. ARC; no hooks, constructor, selector stub or fallback.
#import "AxsHomeBackdropGlassTestUIKitNativeView.h"
#import "AxsHomeBackdropGlassTestUIKitNativeInternal.h"
#import "AxsHomeBackdropGlassTestUIKitNativeBackend.h"
#include <math.h>
#include <string.h>
#import <objc/runtime.h>
#if !__has_feature(objc_arc)
#error View implementation requires ARC
#endif
#include "AxsHomeBackdropGlassTestUIKitNativeAssets.h"

char AxsHomeBackdropGlassTestUIKitNativeAnimationTokenMapKey;
static NSCache *AxsHomeBackdropGlassTestUIKitNative_MeshCache;
static id AxsHomeBackdropGlassTestUIKitNative_LightLUT;
static id AxsHomeBackdropGlassTestUIKitNative_DarkLUT;
static dispatch_once_t AxsHomeBackdropGlassTestUIKitNative_LUTOnce;
static UIImage *AxsHomeBackdropGlassTestUIKitNative_EdgeAttenuationImage;
static UIImage *AxsHomeBackdropGlassTestUIKitNative_EdgeAdditionImage;
static UIImage *AxsHomeBackdropGlassTestUIKitNative_EdgeDarkeningImage;
static dispatch_once_t AxsHomeBackdropGlassTestUIKitNative_AssetsOnce;

// 0x13718, fmaxnm + fcsel clamp, followed by the original platform test.
static double AxsHomeBackdropGlassTestUIKitNative_GlassBlur(NSInteger style, NSInteger scope, NSDictionary *configuration) {
    double r = AxsHomeBackdropGlassTestUIKitNativeDefaultNumber(configuration,@"blurRadius",
                                    (NSUInteger)(scope-1) < 2 ? 0.0 : 2.0);
    r = fmax(r,0.0); if (r > 10.0) r = 10.0;
    if (style == 1 && !AxsHomeBackdropGlassTestUIKitNativeIsOperatingSystemAtLeast(2,17,0,0)) r *= 3.0;
    return r;
}
// 0x13de4: exceptions return NO; nil receiver/empty key are not success.
static BOOL AxsHomeBackdropGlassTestUIKitNative_GlassSet(id receiver, NSString *key, id value) {
    if (!receiver || !key.length) return NO;
    @try { [receiver setValue:value forKey:key]; return YES; }
    @catch (NSException *exception) { (void)exception; return NO; }
}
// 0x137c0: key PATH, with a distinct catch boundary.
static void AxsHomeBackdropGlassTestUIKitNative_GlassSetBlur(id layer, NSNumber *radius) {
    if (!layer || ![@"filters.gaussianBlur.inputRadius" length]) return;
    @try { [layer setValue:radius forKeyPath:@"filters.gaussianBlur.inputRadius"]; }
    @catch (NSException *exception) { (void)exception; }
}
// 0x16db8: NSInvocation, not an unchecked objc_msgSend to CAFilter.
static id AxsHomeBackdropGlassTestUIKitNative_GlassFilter(NSString *name) {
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
static __attribute__((used)) void AxsHomeBackdropGlassTestUIKitNative_GlassPrepareNativeRefractionAssets(void) {
    dispatch_once(&AxsHomeBackdropGlassTestUIKitNative_AssetsOnce, ^{
        {
            NSData *data0=[NSData dataWithBytes:AxsHomeBackdropGlassTestUIKitNative_GlassNativeRefractionPNG0
                                          length:sizeof(AxsHomeBackdropGlassTestUIKitNative_GlassNativeRefractionPNG0)];
            AxsHomeBackdropGlassTestUIKitNative_EdgeAttenuationImage=[UIImage imageWithData:data0 scale:3.0];
        }
        {
            NSData *data1=[NSData dataWithBytes:AxsHomeBackdropGlassTestUIKitNative_GlassNativeRefractionPNG1
                                          length:sizeof(AxsHomeBackdropGlassTestUIKitNative_GlassNativeRefractionPNG1)];
            AxsHomeBackdropGlassTestUIKitNative_EdgeAdditionImage=[UIImage imageWithData:data1 scale:3.0];
        }
        {
            NSData *data2=[NSData dataWithBytes:AxsHomeBackdropGlassTestUIKitNative_GlassNativeRefractionPNG2
                                          length:sizeof(AxsHomeBackdropGlassTestUIKitNative_GlassNativeRefractionPNG2)];
            AxsHomeBackdropGlassTestUIKitNative_EdgeDarkeningImage=[UIImage imageWithData:data2 scale:3.0];
        }
    });
}

// 0x13238: missing class returns nil without entering the allocation call.
static CALayer *AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop(void) {
    Class cls=NSClassFromString(@"CABackdropLayer");
    @try { return cls ? [[cls alloc] init] : nil; }
    @catch (NSException *exception) { (void)exception; return nil; }
}

// Complete 0x16640..0x167c0 block, including nil-image cleanup branches.
static UIImage *AxsHomeBackdropGlassTestUIKitNative_GlassNativeOuterMask(CGSize size,double radius,double scale) {
    NSUInteger width=AxsHomeBackdropGlassTestUIKitNative_GlassNativeCeilUnsigned(size.width*scale);
    NSUInteger height=AxsHomeBackdropGlassTestUIKitNative_GlassNativeCeilUnsigned(size.height*scale);
    if (width<=1) width=1;
    if (height<=1) height=1;
    uint32_t *pixels=calloc(width*height,4);
    if (!pixels) return nil;
    for (NSUInteger y=0;y<height;y++) for (NSUInteger x=0;x<width;x++) {
        double distance=AxsHomeBackdropGlassTestUIKitNative_GlassNativeRoundedRectDistance(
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
static NSString *AxsHomeBackdropGlassTestUIKitNative_GlassColorSignature(UIColor *color) {
    if (!color) return @"nil";
    CGFloat r=0,g=0,b=0,a=0,w=0;
    if (![color getRed:&r green:&g blue:&b alpha:&a] && [color getWhite:&w alpha:&a])
        r=g=b=w;
    return [NSString stringWithFormat:@"%.4f:%.4f:%.4f:%.4f",r,g,b,a];
}
// 0x13f6c + block 0x1b9d0. The ellipse uses DIAMETER, not radius.
static UIImage *AxsHomeBackdropGlassTestUIKitNative_GlassFillImage(double diameter, UIColor *color) {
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
static BOOL AxsHomeBackdropGlassTestUIKitNative_GlassDimension(double v) { return !(v <= 1.0); }
// 0x13a04: cache and preference policy; the geometry backend remains an explicit dependency.
static id AxsHomeBackdropGlassTestUIKitNative_GlassMesh(CGSize size,double radius,NSInteger scope,NSNumber *strengthOverride,NSNumber *heightOverride,NSDictionary *configuration) {
    if (!AxsHomeBackdropGlassTestUIKitNative_GlassDimension(size.width) || !AxsHomeBackdropGlassTestUIKitNative_GlassDimension(size.height)) return nil;
    double strength=strengthOverride ? strengthOverride.doubleValue :
        AxsHomeBackdropGlassTestUIKitNativeDefaultNumber(configuration,@"refractionStrength",
                               scope==1 ? 50.0 : scope==2 ? radius : 20.0);
    double edge;
    if (heightOverride) edge=heightOverride.doubleValue;
    else {
        edge=AxsHomeBackdropGlassTestUIKitNativeDefaultNumber(configuration,@"refractionEdgeDistance",
                                  scope==2 ? radius*0.5 : scope==1 ? 38.0 : 12.0);
        if (scope!=2) { edge=fmax(edge,1.0); if (edge>64.0) edge=64.0; }
    }
    double outer=AxsHomeBackdropGlassTestUIKitNativeDefaultNumber(configuration,@"refractionOuterEdgeDistance",scope==1?2.5:2.0);
    outer=fmax(outer,0.0); if (outer>16.0) outer=16.0;
    double res=AxsHomeBackdropGlassTestUIKitNativeDefaultNumber(configuration,@"meshCornerResolution",12.0);
    res=fmax(res,4.0); if (res>14.0) res=14.0;
    NSInteger resolution=(NSInteger)round(res); // fcvtas, ties away from zero
    if (![NSThread isMainThread])
        return AxsHomeBackdropGlassTestUIKitNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution,scope==2);
    if (!AxsHomeBackdropGlassTestUIKitNative_MeshCache) {
        AxsHomeBackdropGlassTestUIKitNative_MeshCache=[NSCache new]; AxsHomeBackdropGlassTestUIKitNative_MeshCache.countLimit=128;
    }
    NSString *key=[[NSString stringWithFormat:@"%.1fx%.1f@%.1f#%.3f/%.3f/%.3f/%ld",
        round(size.width+size.width)*0.5,round(size.height+size.height)*0.5,
        round(radius+radius)*0.5,strength,edge,outer,(long)resolution]
        stringByAppendingFormat:@"/native:%d",scope==2];
    id mesh=[AxsHomeBackdropGlassTestUIKitNative_MeshCache objectForKey:key];
    if (!mesh) {
        mesh=AxsHomeBackdropGlassTestUIKitNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution,scope==2);
        if (mesh) [AxsHomeBackdropGlassTestUIKitNative_MeshCache setObject:mesh forKey:key];
    }
    return mesh;
}

// 0x1ba6c, called by once thunk 0x5e208: original 32^3 LUTs.
static void AxsHomeBackdropGlassTestUIKitNative_GlassPrepareLUT(void) {
    dispatch_once(&AxsHomeBackdropGlassTestUIKitNative_LUTOnce, ^{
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
            id filter=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"lut"); AxsHomeBackdropGlassTestUIKitNative_GlassSet(filter,@"inputValues",values);
            if (variant==0) AxsHomeBackdropGlassTestUIKitNative_LightLUT=filter;
            else AxsHomeBackdropGlassTestUIKitNative_DarkLUT=filter;
        }
    });
}


static BOOL AxsHomeBackdropGlassTestUIKitNativeAttachedMeshMatches(id attached,id expected) {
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

static BOOL AxsHomeBackdropGlassTestUIKitNativeFilterStructure(CALayer *layer,BOOL needsMatrix,double expectedRadius) {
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

@implementation AxsHomeBackdropGlassTestUIKitNativeView
+ (nullable instancetype)axs_homeBackdropCreateWithFrame:(CGRect)frame {
    if (![NSThread isMainThread]) return nil;
    @try { return [[self alloc] initWithFrame:frame]; }
    @catch (NSException *exception) { (void)exception; return nil; }
}
@synthesize AxsHomeBackdropGlassTestUIKitNative_contentView=_AxsHomeBackdropGlassTestUIKitNative_contentView, AxsHomeBackdropGlassTestUIKitNative_manualBackdropView=_AxsHomeBackdropGlassTestUIKitNative_manualBackdropView;
@synthesize AxsHomeBackdropGlassTestUIKitNative_backdropLayer=_AxsHomeBackdropGlassTestUIKitNative_backdropLayer, AxsHomeBackdropGlassTestUIKitNative_shadowView=_AxsHomeBackdropGlassTestUIKitNative_shadowView, AxsHomeBackdropGlassTestUIKitNative_foregroundView=_AxsHomeBackdropGlassTestUIKitNative_foregroundView;
@synthesize AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer=_AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer, AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer=_AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer;
@synthesize AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared=_AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared, AxsHomeBackdropGlassTestUIKitNative_cachedCornerRadius=_AxsHomeBackdropGlassTestUIKitNative_cachedCornerRadius, AxsHomeBackdropGlassTestUIKitNative_cachedIsDark=_AxsHomeBackdropGlassTestUIKitNative_cachedIsDark;
@synthesize AxsHomeBackdropGlassTestUIKitNative_cachedStyle=_AxsHomeBackdropGlassTestUIKitNative_cachedStyle, AxsHomeBackdropGlassTestUIKitNative_cachedUsesManualBackdrop=_AxsHomeBackdropGlassTestUIKitNative_cachedUsesManualBackdrop;
@synthesize AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled=_AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled, AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize=_AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize;
@synthesize AxsHomeBackdropGlassTestUIKitNative_cachedMeshCornerRadius=_AxsHomeBackdropGlassTestUIKitNative_cachedMeshCornerRadius, AxsHomeBackdropGlassTestUIKitNative_cachedMeshUsesManualBackdrop=_AxsHomeBackdropGlassTestUIKitNative_cachedMeshUsesManualBackdrop;
@synthesize AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform=_AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform;
@synthesize AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop=_AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop, AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask=_AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask;
@synthesize AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer=_AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer, AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow=_AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow;
@synthesize AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip=_AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip, AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow=_AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow;
@synthesize AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip=_AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip, AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation=_AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation;
@synthesize AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition=_AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition, AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening=_AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening;
@synthesize AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask=_AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask, AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop=_AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop;
@synthesize AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage=_AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage, AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial=_AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial;
@synthesize AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop=_AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop, AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme=_AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme, AxsHomeBackdropGlassTestUIKitNative_nativeFillNormal=_AxsHomeBackdropGlassTestUIKitNative_nativeFillNormal;
@synthesize AxsHomeBackdropGlassTestUIKitNative_outerRefractionSize=_AxsHomeBackdropGlassTestUIKitNative_outerRefractionSize, AxsHomeBackdropGlassTestUIKitNative_outerRefractionRadius=_AxsHomeBackdropGlassTestUIKitNative_outerRefractionRadius;
@synthesize AxsHomeBackdropGlassTestUIKitNative_outerRefractionScale=_AxsHomeBackdropGlassTestUIKitNative_outerRefractionScale, AxsHomeBackdropGlassTestUIKitNative_outerRefractionIsDark=_AxsHomeBackdropGlassTestUIKitNative_outerRefractionIsDark;
@synthesize AxsHomeBackdropGlassTestUIKitNative_cachedFillColorSignature=_AxsHomeBackdropGlassTestUIKitNative_cachedFillColorSignature, AxsHomeBackdropGlassTestUIKitNative_cachedShellEnabled=_AxsHomeBackdropGlassTestUIKitNative_cachedShellEnabled;
@synthesize AxsHomeBackdropGlassTestUIKitNative_loggedBackdropUnavailable=_AxsHomeBackdropGlassTestUIKitNative_loggedBackdropUnavailable, AxsHomeBackdropGlassTestUIKitNative_loggedMeshUnavailable=_AxsHomeBackdropGlassTestUIKitNative_loggedMeshUnavailable;
@synthesize AxsHomeBackdropGlassTestUIKitNative_loggedMeshApplyFailed=_AxsHomeBackdropGlassTestUIKitNative_loggedMeshApplyFailed, AxsHomeBackdropGlassTestUIKitNative_meshEnabled=_AxsHomeBackdropGlassTestUIKitNative_meshEnabled;
@synthesize AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences=_AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences, AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences=_AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences;
@synthesize glassFillColorOverride=_glassFillColorOverride, blurRadiusOverride=_blurRadiusOverride;
@synthesize refractionStrengthOverride=_refractionStrengthOverride, refractionHeightOverride=_refractionHeightOverride;
@synthesize backdropColorMatrixOverride=_backdropColorMatrixOverride, AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled=_AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled;
@synthesize AxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled=_AxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled;

// 0x12b94. Gate failure (including backdrop allocation failure) returns nil.
- (instancetype)initWithFrame:(CGRect)frame {
    if (![NSThread isMainThread] || !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        !isfinite(frame.origin.x) || !isfinite(frame.origin.y) || frame.size.width<0 || frame.size.height<0) return nil;
    self=[super initWithFrame:frame];
    if (!self || !NSClassFromString(@"CABackdropLayer") || !NSClassFromString(@"CAFilter") ||
        !NSSelectorFromString(@"filterWithName:") || !NSClassFromString(@"CAMutableMeshTransform") ||
        !NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:")) return nil;
    self.userInteractionEnabled=NO; self.backgroundColor=UIColor.clearColor;
    self.opaque=NO; self.clipsToBounds=NO; self.AxsHomeBackdropGlassTestUIKitNative_meshEnabled=YES; self.AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled=YES;
    self.AxsHomeBackdropGlassTestUIKitNative_contentView=[[UIView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestUIKitNative_contentView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestUIKitNative_contentView.opaque=NO; self.AxsHomeBackdropGlassTestUIKitNative_contentView.clipsToBounds=YES;
    [self addSubview:self.AxsHomeBackdropGlassTestUIKitNative_contentView];
    self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView.contentMode=UIViewContentModeScaleToFill;
    self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView.hidden=YES; [self.AxsHomeBackdropGlassTestUIKitNative_contentView addSubview:self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView];
    self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer=AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop(); // helper 0x13238
    if (!self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer) return nil;
    [self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer];
    self.AxsHomeBackdropGlassTestUIKitNative_foregroundView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.opaque=NO;
    [self addSubview:self.AxsHomeBackdropGlassTestUIKitNative_foregroundView];
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer=[CAGradientLayer layer];
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.startPoint=CGPointMake(0,0); self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.endPoint=CGPointMake(1,1);
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.locations=@[@0.0,@0.18,@0.42,@0.58,@0.82,@1.0];
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer=[CALayer layer];
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer.borderColor=UIColor.whiteColor.CGColor;
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer.borderWidth=0.65;
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.mask=self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer;
    [self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer];
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled=YES;
    [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:0];
    // Probe both filters and a real mesh attachment; never substitute a flat renderer.
    if (!_AxsHomeBackdropGlassTestUIKitNative_filtersConfigured || !AxsHomeBackdropGlassTestUIKitNativeFilterStructure(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,YES,2.0)) return nil;
    if (!AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"colorMatrix")) return nil;
    id probe=AxsHomeBackdropGlassTestUIKitNativeCreateMesh(8,8,4,20,12,2,12,NO);
    if (!probe || !AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"meshTransform",probe)) return nil;
    @try {
        id attached=[self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer valueForKey:@"meshTransform"];
        if (!AxsHomeBackdropGlassTestUIKitNativeAttachedMeshMatches(attached,probe)) return nil;
    } @catch (NSException *exception) { (void)exception; return nil; }
    if (!AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"meshTransform",nil)) return nil;
    self.layer.hidden=YES; // Becomes visible only following a structurally ready host update.

    // No preference IO, registry, Darwin notification or external lifecycle ownership.
    return self;
}
// 0x13270
- (UIColor *)AxsHomeBackdropGlassTestUIKitNative_cc_currentGlassFillColor { return self.glassFillColorOverride ?: [UIColor colorWithWhite:0 alpha:0]; }
// 0x132e8: equal quantized signatures leave the ORIGINAL object in place.
- (void)setGlassFillColorOverride:(UIColor *)color {
    if (![AxsHomeBackdropGlassTestUIKitNative_GlassColorSignature(_glassFillColorOverride) isEqualToString:AxsHomeBackdropGlassTestUIKitNative_GlassColorSignature(color)]) {
        _glassFillColorOverride=color; self.AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared=NO;
    }
}
// 0x13480
- (void)setAxsHomeBackdropGlassTestUIKitNative_glassShellEnabled:(BOOL)value {
    if (_AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled==value) return;
    _AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled=value; self.AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared=NO;
}
// 0x134a8: does not short-circuit equal values.
- (void)setAxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled:(BOOL)value {
    _AxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled=value; self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.hidden=!value;
}
// 0x13504: lock-screen scope wins if both bits were written directly.
- (NSInteger)AxsHomeBackdropGlassTestUIKitNative_cc_preferenceScope { return self.AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences ? 1 : self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences ? 2 : 0; }
// 0x13548 / 0x135b8: mutually exclusive only when switching ON.
- (void)setAxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences:(BOOL)value {
    if (_AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences==value) return;
    _AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences=value; if (value) _AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences=NO;
    [self AxsHomeBackdropGlassTestUIKitNative_cc_applyBackdropBlurRadius]; [self AxsHomeBackdropGlassTestUIKitNative_cc_applyGlassRefractionStrength];
}
- (void)setAxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences:(BOOL)value {
    if (_AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences==value) return;
    _AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences=value; if (value) _AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences=NO;
    [self AxsHomeBackdropGlassTestUIKitNative_cc_applyBackdropBlurRadius]; [self AxsHomeBackdropGlassTestUIKitNative_cc_applyGlassRefractionStrength];
}
// 0x13628
- (void)AxsHomeBackdropGlassTestUIKitNative_cc_applyBackdropBlurRadius {
    double radius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsHomeBackdropGlassTestUIKitNative_GlassBlur(self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle,self.AxsHomeBackdropGlassTestUIKitNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers);
    AxsHomeBackdropGlassTestUIKitNative_GlassSetBlur(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@(radius));
}
// 0x13844: only reapply an already enabled cached mesh, no cache-size mutation.
- (void)AxsHomeBackdropGlassTestUIKitNative_cc_applyGlassRefractionStrength {
    if (!self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled) return;
    CGSize size=self.bounds.size;
    if (!AxsHomeBackdropGlassTestUIKitNative_GlassDimension(size.width) || !AxsHomeBackdropGlassTestUIKitNative_GlassDimension(size.height)) return;
    self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform=AxsHomeBackdropGlassTestUIKitNative_GlassMesh(size,self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshCornerRadius,self.AxsHomeBackdropGlassTestUIKitNative_cc_preferenceScope,
                                     self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers);
    if (self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshUsesManualBackdrop)
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView.layer,@"meshTransform",self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform);
    else AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"meshTransform",self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform);
}
// 0x13e80
- (void)AxsHomeBackdropGlassTestUIKitNative_cc_applyGlassFillAppearance {
    if (!self.AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared) return;
    self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.image=self.AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled ?
        AxsHomeBackdropGlassTestUIKitNative_GlassFillImage(self.AxsHomeBackdropGlassTestUIKitNative_cachedCornerRadius*2.0,[self AxsHomeBackdropGlassTestUIKitNative_cc_currentGlassFillColor]) : nil;
}
// 0x140a8. The tab-bar/no-strength-override case suppresses only visibility.
- (void)AxsHomeBackdropGlassTestUIKitNative_cc_updateDirectionalLensBorderForBounds:(CGRect)bounds cornerRadius:(double)radius
                                   cornerCurve:(NSString *)curve maskedCorners:(NSUInteger)corners isDark:(BOOL)dark {
    BOOL native=self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences && !self.refractionStrengthOverride;
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.hidden=!self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled || native;
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer.frame=bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer.borderWidth=0.65;
    double width=CGRectGetWidth(bounds),height=CGRectGetHeight(bounds);
    double limit=(width<height ? width : height)*0.5;
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer.cornerRadius=fmax(radius<limit ? radius : limit,0.0);
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer.cornerCurve=curve ?: kCACornerCurveCircular;
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderMaskLayer.maskedCorners=corners;
    double a=dark?0.62:0.82,b=dark?0.34:0.48,c=dark?0.015:0.025;
    UIColor *ca=[UIColor colorWithWhite:1 alpha:a],*cb=[UIColor colorWithWhite:1 alpha:b],*cc=[UIColor colorWithWhite:1 alpha:c];
    self.AxsHomeBackdropGlassTestUIKitNative_directionalBorderLayer.colors=@[(__bridge id)ca.CGColor,(__bridge id)cb.CGColor,(__bridge id)cc.CGColor,
        (__bridge id)cc.CGColor,(__bridge id)cb.CGColor,(__bridge id)ca.CGColor];
}
// 0x144c0..0x16db8, v60@0:8B16{CGRect={CGPoint=dd}{CGSize=dd}}20d52.
// AAPCS64: x0=self, x1=_cmd, w2=BOOL, d0..d3=CGRect, d4=radius.
// Only AxsHomeBackdropGlassTestUIKitNative_GlassSet catches KVC exceptions; all other exceptions propagate.
- (void)AxsHomeBackdropGlassTestUIKitNative_cc_updateNativeOuterRefraction:(BOOL)enabled bounds:(CGRect)bounds radius:(double)radius {
    // 0x14674..0x149d0: dismantle outer layers even if inner never existed.
    if ((enabled&1)==0) {
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer removeFromSuperlayer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer=nil;
        self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop=nil; self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask=nil;
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"groupName",nil);
        if (!self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial) return;
        [self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer atIndex:0];
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial removeFromSuperlayer]; self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial=nil;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme=nil; self.AxsHomeBackdropGlassTestUIKitNative_nativeFillNormal=nil;
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop removeFromSuperlayer]; self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop=nil;
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow removeFromSuperlayer]; self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow=nil;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip=nil;
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow removeFromSuperlayer]; self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow=nil;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip=nil;
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation removeFromSuperlayer];
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition removeFromSuperlayer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation=nil; self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition=nil;
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening removeFromSuperlayer]; self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening=nil;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask=nil; self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop=nil;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage=nil;
        self.layer.shadowOpacity=0.0f; self.layer.shadowPath=NULL;
        self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer.filters=nil;
        [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle];
        return;
    }
    // 0x14520..0x14670 / 0x149d4..0x15c44: one-time native layer tree.
    if (!self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial) {
        self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop=AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop();
        NSString *group=[NSString stringWithFormat:@"AxsHomeBackdropGlassTestUIKitNativeTab-%p",self];
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop,@"groupName",group);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop,@"scale",@0.5);
        id sourceBlur=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(sourceBlur,@"inputRadius",@0.0);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop,@"filters",sourceBlur ? @[sourceBlur] : @[]);
        [self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop atIndex:0];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial=[CALayer layer];
        [self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial above:self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop];
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme=AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop();
        self.AxsHomeBackdropGlassTestUIKitNative_nativeFillNormal=AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop();
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"groupName",group);
        // Keep the original array literal/fast enumeration (nil is not skipped).
        for (CALayer *fill in @[self.AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme,self.AxsHomeBackdropGlassTestUIKitNative_nativeFillNormal]) {
            id blur=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"gaussianBlur");
            double scale=self.window.screen.scale;
            if (scale==0.0) scale=UIScreen.mainScreen.scale;
            AxsHomeBackdropGlassTestUIKitNative_GlassSet(blur,@"inputRadius",@(8.0/(scale*3.4641016151377544)));
            AxsHomeBackdropGlassTestUIKitNative_GlassSet(blur,@"inputNormalizeEdges",@YES);
            AxsHomeBackdropGlassTestUIKitNative_GlassSet(fill,@"filters",blur ? @[blur] : @[]);
            AxsHomeBackdropGlassTestUIKitNative_GlassSet(fill,@"scale",@0.5); AxsHomeBackdropGlassTestUIKitNative_GlassSet(fill,@"groupName",group);
            [self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial addSublayer:fill];
        }
        self.AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme.opacity=0.9f; self.AxsHomeBackdropGlassTestUIKitNative_nativeFillNormal.opacity=0.5f;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow=[CALayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow.shadowColor=UIColor.blackColor.CGColor;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow.shadowOpacity=0.06f;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow.shadowRadius=5.0;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow.shadowOffset=CGSizeMake(0.0,8.0);
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip=[CAShapeLayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip.fillColor=UIColor.whiteColor.CGColor;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow.mask=self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip;
        [self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow=[CALayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow.shadowColor=UIColor.blackColor.CGColor;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow.shadowOpacity=0.04f;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow.shadowRadius=4.0;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow.shadowOffset=CGSizeMake(0.0,8.0);
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip=[CAShapeLayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip.fillColor=UIColor.whiteColor.CGColor;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip.fillRule=kCAFillRuleEvenOdd;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow.mask=self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip;
        [self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow];
        // 0x152c8..0x152d0: CMN #1 means token != -1, NOT token != 1.
        // 0x16dac calls the once thunk and branches back to 0x152d4.
        if (AxsHomeBackdropGlassTestUIKitNative_AssetsOnce!=(dispatch_once_t)-1)
            AxsHomeBackdropGlassTestUIKitNative_GlassPrepareNativeRefractionAssets();
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening=[CALayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop=AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop();
        id darkBlur=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(darkBlur,@"inputRadius",@0);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop,@"filters",darkBlur ? @[darkBlur] : @[]);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop,@"scale",@1.0);
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask=[CALayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask.contents=(__bridge id)AxsHomeBackdropGlassTestUIKitNative_EdgeDarkeningImage.CGImage;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask.contentsScale=3.0;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask.contentsCenter=CGRectMake(0.171875,0.0,0.65625,1.0);
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening.mask=self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask;
        id curves=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"curves");
        NSArray *curveValues=@[@0,@0.03333333333333333,@0.26666666666666666,@0.7];
        for (NSString *channel in @[@"inputRedValues",@"inputGreenValues",@"inputBlueValues"])
            AxsHomeBackdropGlassTestUIKitNative_GlassSet(curves,channel,curveValues);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening,@"filters",curves ? @[curves] : @[]);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening,@"scale",@1.0);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening,@"allowsInPlaceFiltering",@NO);
        [self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation=[CALayer layer]; self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition=[CALayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation.backgroundColor=UIColor.blackColor.CGColor;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage=AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop();
        id additionBlur=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(additionBlur,@"inputRadius",@0);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage,@"filters",additionBlur ? @[additionBlur] : @[]);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage,@"scale",@1.0);
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage];
        CALayer *attenuationMask=[CALayer layer],*additionMask=[CALayer layer];
        attenuationMask.contents=(__bridge id)AxsHomeBackdropGlassTestUIKitNative_EdgeAttenuationImage.CGImage;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation.mask=attenuationMask;
        additionMask.contents=(__bridge id)AxsHomeBackdropGlassTestUIKitNative_EdgeAdditionImage.CGImage;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition.mask=additionMask;
        id matrix=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"colorMatrix");
        const float values[20]={1,0,0,0,0.25,0,1,0,0,0.25,0,0,1,0,0.25,0,0,0,1,0};
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(matrix,@"inputColorMatrix",[NSValue valueWithBytes:values
            objCType:"{CAColorMatrix=ffffffffffffffffffff}"]);
        self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition.filters=matrix ? @[matrix] : @[];
        for (CALayer *edge in @[self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation,self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition]) {
            edge.mask.contentsScale=3.0;
            edge.mask.contentsCenter=CGRectMake(0.171875,0.0,0.65625,1.0);
            [self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.layer addSublayer:edge];
        }
        [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle];
    }
    // 0x15c48..0x15dd8: always update these frames and extreme blend mode,
    // even when the later size/radius/scale cache permits an early return.
    self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_nativeSourceBackdrop.frame=bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_nativeFillNormal.frame=bounds;
    BOOL dark=self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeFillExtreme.compositingFilter=dark ? @"darkenBlendMode" : @"lightenBlendMode";
    double scale=self.window.screen.scale;
    if (scale==0.0) scale=UIScreen.mainScreen.scale;
    BOOL hadOuter=self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop!=nil;
    BOOL refreshFilters=!hadOuter;
    if (hadOuter) refreshFilters=(self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionIsDark!=dark);
    else {
        // 0x15e14..0x160e8: only this failed allocation exits early.
        self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop=AxsHomeBackdropGlassTestUIKitNative_GlassNativeBackdrop();
        if (!self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop) return;
        self.AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer=[CALayer layer]; self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask=[CALayer layer];
        self.AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer.mask=self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask;
        [self.AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer addSublayer:self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop];
        NSString *group=[NSString stringWithFormat:@"AxsHomeBackdropGlassTestUIKitNativeTab-%p",self];
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"groupName",group);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop,@"groupName",group);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop,@"scale",@0.5);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop,@"marginWidth",@20.0);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop,@"ignoresScreenClip",@YES);
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop,@"allowsInPlaceFiltering",@NO);
        [self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer above:self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial];
    }
    if (refreshFilters) { // 0x160ec..0x161c8
        id blur=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(blur,@"inputRadius",@(5.0/(scale*3.4641016151377544)));
        NSMutableArray *filters=[NSMutableArray array];
        if (blur) [filters addObject:blur];
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop,@"filters",filters);
        self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionIsDark=dark;
    }
    // 0x161cc..0x16214: size is exact; radius tolerance is STRICT < .01.
    if (hadOuter) {
        CGSize previous=self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionSize;
        if (bounds.size.width==previous.width && bounds.size.height==previous.height &&
            fabs(radius-self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionRadius)<0.01 && scale==self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionScale)
            return;
    }
    // 0x16218..0x1663c: retain the original nonzero CGRect origins.
    self.AxsHomeBackdropGlassTestUIKitNative_nativeOuterContainer.frame=bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAdditionImage.frame=self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition.bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation.mask.frame=self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAttenuation.bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition.mask.frame=self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeAddition.bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkMask.frame=self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening.bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkBackdrop.frame=self.AxsHomeBackdropGlassTestUIKitNative_nativeEdgeDarkening.bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop.frame=CGRectInset(bounds,-20.0,-20.0);
    self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask.contentsScale=scale;
    { // 0x16640..0x167f8: allocation failure writes nil contents, then continues.
        UIImage *mask=AxsHomeBackdropGlassTestUIKitNative_GlassNativeOuterMask(bounds.size,radius,scale);
        self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionMask.contents=(__bridge id)mask.CGImage;
    }
    // 0x167fc..0x1697c: shared rounded path, ring stroke cap/join both round.
    UIBezierPath *rounded=[UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:radius];
    self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip.frame=bounds;
    self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadowClip.path=rounded.CGPath;
    CGPathRef stroke=CGPathCreateCopyByStrokingPath(rounded.CGPath,NULL,4.0,
        kCGLineCapRound,kCGLineJoinRound,0.0);
    self.AxsHomeBackdropGlassTestUIKitNative_nativeRingShadow.shadowPath=stroke;
    CGPathRelease(stroke);
    self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadow.shadowPath=rounded.CGPath;
    // 0x16980..0x16a98: even-odd ambient mask is rect minus rounded inset.
    self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip.frame=CGRectInset(bounds,-24.0,-24.0);
    UIBezierPath *ambient=[UIBezierPath bezierPathWithRect:self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip.bounds];
    [ambient appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectOffset(bounds,24.0,24.0)
        cornerRadius:radius]];
    self.AxsHomeBackdropGlassTestUIKitNative_nativeAmbientShadowClip.path=ambient.CGPath;
    // 0x16a9c..0x16d24: hold the receiver across factory invocation; do not
    // catch exceptions, substitute a mesh, or skip the nil mesh KVC write.
    CALayer *outer=self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionBackdrop;
    id mesh=AxsHomeBackdropGlassTestUIKitNative_GlassNativeOuterMesh(bounds.size,radius);
    AxsHomeBackdropGlassTestUIKitNative_GlassSet(outer,@"meshTransform",mesh);
    self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionSize=bounds.size; self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionRadius=radius;
    self.AxsHomeBackdropGlassTestUIKitNative_outerRefractionScale=scale;
}

// 0x17040. Original class has NO layoutSubviews implementation.
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    if (self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences && self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer &&
        previous.userInterfaceStyle!=self.traitCollection.userInterfaceStyle &&
        self.bounds.size.width>1.0 && self.bounds.size.height>1.0)
        [self AxsHomeBackdropGlassTestUIKitNative_updateForHostView:self preferredStyle:self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle];
}
// 0x17168 / 0x171f0. nil-to-nil still enters: messaging nil isEqual: returns NO.
- (void)setBlurRadiusOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_blurRadiusOverride isEqual:value]) return;
    _blurRadiusOverride=value; [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle];
}
- (void)setBackdropColorMatrixOverride:(NSArray *)value {
    if (value && (![value isKindOfClass:NSArray.class] || value.count!=20)) return;
    for (id number in value) if (![number isKindOfClass:NSNumber.class] || !isfinite([number doubleValue])) return;
    if ([_backdropColorMatrixOverride isEqual:value]) return;
    _backdropColorMatrixOverride=[value copy]; [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle];
}
// 0x17280 / 0x17310. Do not invent immediate mesh regeneration here.
- (void)setRefractionHeightOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionHeightOverride isEqual:value]) return;
    _refractionHeightOverride=value; self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize=CGSizeZero; self.layer.hidden=YES; [self setNeedsLayout];
}
- (void)setRefractionStrengthOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionStrengthOverride isEqual:value]) return;
    _refractionStrengthOverride=value; self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize=CGSizeZero; self.layer.hidden=YES; [self setNeedsLayout];
}
// 0x173a0. Original raw double tables: 0x6da90/0x6db30/0x6dbd0.
- (void)AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:(NSInteger)style {
    _AxsHomeBackdropGlassTestUIKitNative_filtersConfigured=NO;
    static const double darkMatrix[20]={1.23622,-0.2146564,-0.0215636,0,0.125,-0.0637731,1.0854616,-0.0216885,0,0.125,-0.0638473,-0.2144927,1.27834,0,0.125,0,0,0,1,0};
    static const double lightMatrix[20]={0.8630544,-0.3262024,-0.032852,0,0.52,-0.0969405,0.6338847,-0.0329442,0,0.52,-0.0969953,-0.3260815,0.9270768,0,0.52,0,0,0,1,0};
    static const double normalMatrix[20]={1.420862,-0.382345,-0.038517,0,0,-0.113621,1.152207,-0.038586,0,0,-0.11369,-0.382207,1.495897,0,0,0,0,0,1,0};
    id gaussian=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"gaussianBlur"); if (!gaussian) return;
    NSNumber *override=self.blurRadiusOverride;
    AxsHomeBackdropGlassTestUIKitNative_GlassSet(gaussian,@"inputRadius",override ?: @(AxsHomeBackdropGlassTestUIKitNative_GlassBlur(style,self.AxsHomeBackdropGlassTestUIKitNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers)));
    if (self.backdropColorMatrixOverride.count==20) AxsHomeBackdropGlassTestUIKitNative_GlassSet(gaussian,@"inputNormalizeEdges",@YES);
    NSMutableArray *filters=[NSMutableArray array];
    BOOL native=self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences && !self.refractionStrengthOverride && self.backdropColorMatrixOverride.count!=20;
    if (style==0 || self.backdropColorMatrixOverride.count==20 || native) {
        id matrix=AxsHomeBackdropGlassTestUIKitNative_GlassFilter(@"colorMatrix");
        if (matrix) {
            BOOL dark=self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
            const double *defaults=native ? (dark?darkMatrix:lightMatrix) : normalMatrix;
            float values[20];
            for (NSUInteger i=0;i<20;i++)
                values[i]=(float)(self.backdropColorMatrixOverride.count==20 ?
                    [self.backdropColorMatrixOverride[i] doubleValue] : defaults[i]);
            NSValue *value=[NSValue valueWithBytes:values objCType:"{CAColorMatrix=ffffffffffffffffffff}"];
            AxsHomeBackdropGlassTestUIKitNative_GlassSet(matrix,@"inputColorMatrix",value); AxsHomeBackdropGlassTestUIKitNative_GlassSet(matrix,@"inputBackdropAware",@YES);
            if (native && self.AxsHomeBackdropGlassTestUIKitNative_nativeInnerMaterial) {
                AxsHomeBackdropGlassTestUIKitNative_GlassPrepareLUT(); id lut=dark?AxsHomeBackdropGlassTestUIKitNative_DarkLUT:AxsHomeBackdropGlassTestUIKitNative_LightLUT;
                self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer.filters=lut ? @[lut,matrix] : @[matrix];
            } else {
                self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer.filters=nil; [filters addObject:matrix];
            }
        }
    }
    if (self.backdropColorMatrixOverride.count==20) [filters insertObject:gaussian atIndex:0];
    else [filters addObject:gaussian];
    _AxsHomeBackdropGlassTestUIKitNative_filtersConfigured=AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"filters",filters);
    NSNumber *scale=self.backdropColorMatrixOverride.count==20 ? @0.25 :
        !self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences ? @0.4 : self.refractionStrengthOverride ? @1.0 : @0.5;
    _AxsHomeBackdropGlassTestUIKitNative_filtersConfigured=AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"scale",scale) && _AxsHomeBackdropGlassTestUIKitNative_filtersConfigured;
    if (self.backdropColorMatrixOverride.count==20)
        AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"groupName",[NSString stringWithFormat:@"AxsHomeBackdropGlassTestUIKitNativeSelection-%p",self]);
    self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer.rasterizationScale=1.0;
}
// 0x17a6c / 0x17a74: real dynamic dispatch, not C forwarding aliases.
- (void)AxsHomeBackdropGlassTestUIKitNative_updateForHostView:(UIView *)host { [self AxsHomeBackdropGlassTestUIKitNative_updateForHostView:host preferredStyle:0]; }
- (void)AxsHomeBackdropGlassTestUIKitNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style {
    [self AxsHomeBackdropGlassTestUIKitNative_updateForHostView:host preferredStyle:style sourceView:nil];
}
// 0x17a7c. Full IMP control flow; original native callee 0x144c0 is recovered above.
- (void)AxsHomeBackdropGlassTestUIKitNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style sourceView:(UIView *)source {
    if (!host || source) return;
    BOOL dark=host.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    double radius=fmax(host.layer.cornerRadius,0.0);
    double width=CGRectGetWidth(self.bounds),height=CGRectGetHeight(self.bounds);
    double limit=(width<height ? width : height)*0.5; // fcsel mi, not fminnm
    radius=radius<limit ? radius : limit;
    CALayer *backdrop=self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer; Class backdropClass=NSClassFromString(@"CABackdropLayer");
    BOOL available=backdrop && backdropClass && [backdrop isKindOfClass:backdropClass];
    if (!available && !self.AxsHomeBackdropGlassTestUIKitNative_loggedBackdropUnavailable) self.AxsHomeBackdropGlassTestUIKitNative_loggedBackdropUnavailable=YES;
    CGRect bounds=self.bounds; CGSize size=bounds.size;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
    self.AxsHomeBackdropGlassTestUIKitNative_contentView.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer.cornerRadius=radius;
    self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer.maskedCorners=host.layer.maskedCorners;
    self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer.cornerCurve=self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences ? kCACornerCurveCircular :
        host.layer.cornerCurve ?: kCACornerCurveCircular;
    // Integration adaptation of 0x17d94: maintain only our corner animation copies.
    // Source timing/delegate and cancelled/replaced keys must not restart native work.
    CALayer *from=host.layer,*to=self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer;
    NSString *prefix=@"AxsHomeBackdropGlassTestUIKitNative.cornerRadius.";
    NSMutableSet *wanted=[NSMutableSet set];
    NSMutableDictionary *sourceTokens=objc_getAssociatedObject(from,&AxsHomeBackdropGlassTestUIKitNativeAnimationTokenMapKey);
    if (![sourceTokens isKindOfClass:NSMutableDictionary.class]) sourceTokens=[NSMutableDictionary dictionary];
    NSMutableDictionary *targetTokens=objc_getAssociatedObject(to,&AxsHomeBackdropGlassTestUIKitNativeAnimationTokenMapKey);
    if (![targetTokens isKindOfClass:NSMutableDictionary.class]) targetTokens=[NSMutableDictionary dictionary];
    objc_setAssociatedObject(to,&AxsHomeBackdropGlassTestUIKitNativeAnimationTokenMapKey,targetTokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
    self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer.frame=bounds; self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.frame=bounds;
    NSString *curve=host.layer.cornerCurve ?: kCACornerCurveCircular;
    [self AxsHomeBackdropGlassTestUIKitNative_cc_updateDirectionalLensBorderForBounds:bounds cornerRadius:radius cornerCurve:curve
                                    maskedCorners:host.layer.maskedCorners isDark:dark];
    BOOL manual=source!=nil;
    self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView.hidden=!manual; self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer.hidden=manual || !available;
    // Manual sources deliberately unsupported: public facade always supplies nil.
    double blurRadius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsHomeBackdropGlassTestUIKitNative_GlassBlur(style,self.AxsHomeBackdropGlassTestUIKitNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers);
    if (!manual) {
        if (self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle!=style || (self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences && self.AxsHomeBackdropGlassTestUIKitNative_cachedIsDark!=dark))
            [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:style];
        else AxsHomeBackdropGlassTestUIKitNative_GlassSetBlur(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@(blurRadius));
    }
    BOOL shellChanged=!self.AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared || fabs(self.AxsHomeBackdropGlassTestUIKitNative_cachedCornerRadius-radius)>0.5 ||
        self.AxsHomeBackdropGlassTestUIKitNative_cachedIsDark!=dark || self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle!=style || self.AxsHomeBackdropGlassTestUIKitNative_cachedUsesManualBackdrop!=manual ||
        self.AxsHomeBackdropGlassTestUIKitNative_cachedShellEnabled!=self.AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled ||
        ![self.AxsHomeBackdropGlassTestUIKitNative_cachedFillColorSignature isEqualToString:AxsHomeBackdropGlassTestUIKitNative_GlassColorSignature([self AxsHomeBackdropGlassTestUIKitNative_cc_currentGlassFillColor])];
    if (shellChanged) {
        self.AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared=YES; self.AxsHomeBackdropGlassTestUIKitNative_cachedCornerRadius=radius; self.AxsHomeBackdropGlassTestUIKitNative_cachedIsDark=dark;
        self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle=style; self.AxsHomeBackdropGlassTestUIKitNative_cachedUsesManualBackdrop=manual; self.AxsHomeBackdropGlassTestUIKitNative_cachedShellEnabled=self.AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled;
        self.AxsHomeBackdropGlassTestUIKitNative_cachedFillColorSignature=AxsHomeBackdropGlassTestUIKitNative_GlassColorSignature([self AxsHomeBackdropGlassTestUIKitNative_cc_currentGlassFillColor]);
        UIColor *color=[self AxsHomeBackdropGlassTestUIKitNative_cc_currentGlassFillColor];
        self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.image=self.AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled ? AxsHomeBackdropGlassTestUIKitNative_GlassFillImage(radius+radius,color) : nil;
    }
    self.AxsHomeBackdropGlassTestUIKitNative_foregroundView.alpha=manual ? 0.34 : available ? 1.0 : style==1 ? 0.18 : 0.32;
    BOOL dimensions=size.width>1.0 && size.height>1.0; // csel le excludes unordered here
    BOOL native=self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences && self.AxsHomeBackdropGlassTestUIKitNative_meshEnabled && !self.refractionStrengthOverride && !manual && dimensions;
    // Recovered native IMP is implemented here; public main-scope facade leaves it disabled.
    [self AxsHomeBackdropGlassTestUIKitNative_cc_updateNativeOuterRefraction:native bounds:bounds radius:radius];
    BOOL enabled=self.AxsHomeBackdropGlassTestUIKitNative_meshEnabled && dimensions;
    CGSize cached=self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize;
    BOOL meshChanged=self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled!=enabled || cached.width!=size.width || cached.height!=size.height ||
        fabs(self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshCornerRadius-radius)>0.5 || self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshUsesManualBackdrop!=manual;
    if (!enabled) {
        if (self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled || self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform) {
            CALayer *old=self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshUsesManualBackdrop ? self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView.layer : self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer;
            AxsHomeBackdropGlassTestUIKitNative_GlassSet(old,@"meshTransform",nil);
        }
        self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform=nil; self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled=NO;
        self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize=size; self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshCornerRadius=radius; self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshUsesManualBackdrop=manual;
    } else if (meshChanged) {
        self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform=AxsHomeBackdropGlassTestUIKitNative_GlassMesh(size,radius,self.AxsHomeBackdropGlassTestUIKitNative_cc_preferenceScope,
            self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers);
        self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled=YES; self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize=size;
        self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshCornerRadius=radius; self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshUsesManualBackdrop=manual;
        if (!self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform) {
            if (!self.AxsHomeBackdropGlassTestUIKitNative_loggedMeshUnavailable) self.AxsHomeBackdropGlassTestUIKitNative_loggedMeshUnavailable=YES;
        } else {
            BOOL applied=NO;
            if (manual) applied=AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_manualBackdropView.layer,@"meshTransform",self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform);
            else if (available) applied=AxsHomeBackdropGlassTestUIKitNative_GlassSet(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,@"meshTransform",self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform);
            if (!applied && !self.AxsHomeBackdropGlassTestUIKitNative_loggedMeshApplyFailed) self.AxsHomeBackdropGlassTestUIKitNative_loggedMeshApplyFailed=YES;
        }
    }
    } @finally { [CATransaction commit]; }
}

- (NSDictionary *)AxsHomeBackdropGlassTestUIKitNative_configurationNumbers { return _AxsHomeBackdropGlassTestUIKitNative_configurationNumbers; }
- (void)setAxsHomeBackdropGlassTestUIKitNative_configurationNumbers:(NSDictionary *)value {
    if (value && ![value isKindOfClass:NSDictionary.class]) return;
    NSMutableDictionary *clean=[NSMutableDictionary dictionary];
    for (NSString *key in @[@"blurRadius",@"refractionStrength",@"refractionEdgeDistance",@"refractionOuterEdgeDistance",@"meshCornerResolution"]) {
        id number=value[key];
        if ([number isKindOfClass:NSNumber.class] && isfinite([number doubleValue])) clean[key]=number;
    }
    _AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=[clean copy];
    self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize=CGSizeZero;
    self.layer.hidden=YES;
    [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle];
}
- (BOOL)axs_homeBackdropNativeReady {
    if (![NSThread isMainThread] || !_AxsHomeBackdropGlassTestUIKitNative_filtersConfigured ||
        !self.AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared || !self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshEnabled ||
        self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences || self.AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences ||
        self.AxsHomeBackdropGlassTestUIKitNative_cachedUsesManualBackdrop || !self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform) return NO;
    CGSize size=self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !CGSizeEqualToSize(size,self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize)) return NO;
    if (self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer.superlayer!=self.layer ||
        self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer.superlayer!=self.AxsHomeBackdropGlassTestUIKitNative_contentView.layer ||
        ![self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer isKindOfClass:NSClassFromString(@"CABackdropLayer")]) return NO;
    double blur=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue :
        AxsHomeBackdropGlassTestUIKitNative_GlassBlur(self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle,0,self.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers);
    if (!AxsHomeBackdropGlassTestUIKitNativeFilterStructure(self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer,self.AxsHomeBackdropGlassTestUIKitNative_cachedStyle==0 || self.backdropColorMatrixOverride.count==20,blur)) return NO;
    @try {
        id mesh=[self.AxsHomeBackdropGlassTestUIKitNative_backdropLayer valueForKey:@"meshTransform"];
        return AxsHomeBackdropGlassTestUIKitNativeAttachedMeshMatches(mesh,self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshTransform);
    } @catch (NSException *exception) { (void)exception; return NO; }
}
- (void)axs_homeBackdropUpdateForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread]) return;
    self.layer.hidden=YES;
    CGSize size=self.bounds.size;
    if (!host || !isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !isfinite(host.layer.cornerRadius) || !isfinite(self.bounds.origin.x) || !isfinite(self.bounds.origin.y) ||
        (style!=0 && style!=1)) { _AxsHomeBackdropGlassTestUIKitNative_filtersConfigured=NO; return; }
    self.AxsHomeBackdropGlassTestUIKitNative_usesTabBarPreferences=NO; self.AxsHomeBackdropGlassTestUIKitNative_usesLockScreenCoverPreferences=NO;
    @try {
        if (!_AxsHomeBackdropGlassTestUIKitNative_filtersConfigured) [self AxsHomeBackdropGlassTestUIKitNative_cc_installBackdropFiltersForStyle:style];
        [self AxsHomeBackdropGlassTestUIKitNative_updateForHostView:host preferredStyle:style sourceView:nil];
        self.layer.hidden=![self axs_homeBackdropNativeReady];
    } @catch (NSException *exception) { (void)exception; _AxsHomeBackdropGlassTestUIKitNative_filtersConfigured=NO; self.layer.hidden=YES; }
}

// Used only by explicit non-Dock route owners after an update readback failed.
// Cached geometry can still match after UIKit/CA has reset the live filter/mesh.
// Reinstall once in the same transaction; never enqueue retries or relax readiness.
- (BOOL)axs_homeBackdropRebuildForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread] || !host || (style!=0 && style!=1)) return NO;
    _AxsHomeBackdropGlassTestUIKitNative_filtersConfigured=NO;
    self.AxsHomeBackdropGlassTestUIKitNative_cachedMeshSize=CGSizeZero;
    self.AxsHomeBackdropGlassTestUIKitNative_cachedShellPrepared=NO;
    [self axs_homeBackdropUpdateForHost:host style:style];
    return [self axs_homeBackdropNativeReady];
}

// ARC emits original .cxx_destruct (0x19658) for the 31 strong ivars, in reverse declaration order.
@end
