// Offline instruction recovery. ARC; no hooks, constructor, selector stub or fallback.
#import "AxsHomeBackdropGlassTestNativeView.h"
#import "AxsHomeBackdropGlassTestNativeInternal.h"
#import "AxsHomeBackdropGlassTestNativeBackend.h"
#include <math.h>
#include <string.h>
#import <objc/runtime.h>
#if !__has_feature(objc_arc)
#error View implementation requires ARC
#endif
#include "AxsHomeBackdropGlassTestNativeAssets.h"

char AxsHomeBackdropGlassTestNativeAnimationTokenMapKey;
static char AxsHomeBackdropGlassTestNativeOriginalSearchLifecycleKey;
static char AxsHomeBackdropGlassTestNativeOriginalWidgetLifecycleKey;
static BOOL AxsHomeBackdropGlassTestNativeUsesOriginalSearchLifecycle(id view) {
    return [objc_getAssociatedObject(view,&AxsHomeBackdropGlassTestNativeOriginalSearchLifecycleKey) boolValue];
}
static BOOL AxsHomeBackdropGlassTestNativeUsesOriginalWidgetLifecycle(id view) {
    return [objc_getAssociatedObject(view,&AxsHomeBackdropGlassTestNativeOriginalWidgetLifecycleKey) boolValue];
}
static NSCache *AxsHomeBackdropGlassTestNative_MeshCache;
static id AxsHomeBackdropGlassTestNative_LightLUT;
static id AxsHomeBackdropGlassTestNative_DarkLUT;
static dispatch_once_t AxsHomeBackdropGlassTestNative_LUTOnce;
static UIImage *AxsHomeBackdropGlassTestNative_EdgeAttenuationImage;
static UIImage *AxsHomeBackdropGlassTestNative_EdgeAdditionImage;
static UIImage *AxsHomeBackdropGlassTestNative_EdgeDarkeningImage;
static dispatch_once_t AxsHomeBackdropGlassTestNative_AssetsOnce;

// 0x13718, fmaxnm + fcsel clamp, followed by the original platform test.
static double AxsHomeBackdropGlassTestNative_GlassBlur(NSInteger style, NSInteger scope, NSDictionary *configuration) {
    double r = AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"blurRadius",
                                    (NSUInteger)(scope-1) < 2 ? 0.0 : 2.0);
    r = fmax(r,0.0); if (r > 10.0) r = 10.0;
    if (style == 1 && !AxsHomeBackdropGlassTestNativeIsOperatingSystemAtLeast(2,17,0,0)) r *= 3.0;
    return r;
}
// 0x13de4: exceptions return NO; nil receiver/empty key are not success.
static BOOL AxsHomeBackdropGlassTestNative_GlassSet(id receiver, NSString *key, id value) {
    if (!receiver || !key.length) return NO;
    @try { [receiver setValue:value forKey:key]; return YES; }
    @catch (NSException *exception) { (void)exception; return NO; }
}
// 0x137c0: key PATH, with a distinct catch boundary.
static void AxsHomeBackdropGlassTestNative_GlassSetBlur(id layer, NSNumber *radius) {
    if (!layer || ![@"filters.gaussianBlur.inputRadius" length]) return;
    @try { [layer setValue:radius forKeyPath:@"filters.gaussianBlur.inputRadius"]; }
    @catch (NSException *exception) { (void)exception; }
}
// 0x16db8: NSInvocation, not an unchecked objc_msgSend to CAFilter.
static id AxsHomeBackdropGlassTestNative_GlassFilter(NSString *name) {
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
static __attribute__((used)) void AxsHomeBackdropGlassTestNative_GlassPrepareNativeRefractionAssets(void) {
    dispatch_once(&AxsHomeBackdropGlassTestNative_AssetsOnce, ^{
        {
            NSData *data0=[NSData dataWithBytes:AxsHomeBackdropGlassTestNative_GlassNativeRefractionPNG0
                                          length:sizeof(AxsHomeBackdropGlassTestNative_GlassNativeRefractionPNG0)];
            AxsHomeBackdropGlassTestNative_EdgeAttenuationImage=[UIImage imageWithData:data0 scale:3.0];
        }
        {
            NSData *data1=[NSData dataWithBytes:AxsHomeBackdropGlassTestNative_GlassNativeRefractionPNG1
                                          length:sizeof(AxsHomeBackdropGlassTestNative_GlassNativeRefractionPNG1)];
            AxsHomeBackdropGlassTestNative_EdgeAdditionImage=[UIImage imageWithData:data1 scale:3.0];
        }
        {
            NSData *data2=[NSData dataWithBytes:AxsHomeBackdropGlassTestNative_GlassNativeRefractionPNG2
                                          length:sizeof(AxsHomeBackdropGlassTestNative_GlassNativeRefractionPNG2)];
            AxsHomeBackdropGlassTestNative_EdgeDarkeningImage=[UIImage imageWithData:data2 scale:3.0];
        }
    });
}

// 0x13238: missing class returns nil without entering the allocation call.
static CALayer *AxsHomeBackdropGlassTestNative_GlassNativeBackdrop(void) {
    Class cls=NSClassFromString(@"CABackdropLayer");
    @try { return cls ? [[cls alloc] init] : nil; }
    @catch (NSException *exception) { (void)exception; return nil; }
}

// Complete 0x16640..0x167c0 block, including nil-image cleanup branches.
static UIImage *AxsHomeBackdropGlassTestNative_GlassNativeOuterMask(CGSize size,double radius,double scale) {
    NSUInteger width=AxsHomeBackdropGlassTestNative_GlassNativeCeilUnsigned(size.width*scale);
    NSUInteger height=AxsHomeBackdropGlassTestNative_GlassNativeCeilUnsigned(size.height*scale);
    if (width<=1) width=1;
    if (height<=1) height=1;
    uint32_t *pixels=calloc(width*height,4);
    if (!pixels) return nil;
    for (NSUInteger y=0;y<height;y++) for (NSUInteger x=0;x<width;x++) {
        double distance=AxsHomeBackdropGlassTestNative_GlassNativeRoundedRectDistance(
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
static NSString *AxsHomeBackdropGlassTestNative_GlassColorSignature(UIColor *color) {
    if (!color) return @"nil";
    CGFloat r=0,g=0,b=0,a=0,w=0;
    if (![color getRed:&r green:&g blue:&b alpha:&a] && [color getWhite:&w alpha:&a])
        r=g=b=w;
    return [NSString stringWithFormat:@"%.4f:%.4f:%.4f:%.4f",r,g,b,a];
}
// 0x13f6c + block 0x1b9d0. The ellipse uses DIAMETER, not radius.
static UIImage *AxsHomeBackdropGlassTestNative_GlassFillImage(double diameter, UIColor *color) {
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
static BOOL AxsHomeBackdropGlassTestNative_GlassDimension(double v) { return !(v <= 1.0); }
// 0x13a04: cache and preference policy; the geometry backend remains an explicit dependency.
static id AxsHomeBackdropGlassTestNative_GlassMesh(CGSize size,double radius,NSInteger scope,NSNumber *strengthOverride,NSNumber *heightOverride,NSDictionary *configuration) {
    if (!AxsHomeBackdropGlassTestNative_GlassDimension(size.width) || !AxsHomeBackdropGlassTestNative_GlassDimension(size.height)) return nil;
    double strength=strengthOverride ? strengthOverride.doubleValue :
        AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"refractionStrength",
                               scope==1 ? 50.0 : scope==2 ? radius : 20.0);
    double edge;
    if (heightOverride) edge=heightOverride.doubleValue;
    else {
        edge=AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"refractionEdgeDistance",
                                  scope==2 ? radius*0.5 : scope==1 ? 38.0 : 12.0);
        if (scope!=2) { edge=fmax(edge,1.0); if (edge>64.0) edge=64.0; }
    }
    double outer=AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"refractionOuterEdgeDistance",scope==1?2.5:2.0);
    outer=fmax(outer,0.0); if (outer>16.0) outer=16.0;
    double res=AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"meshCornerResolution",12.0);
    res=fmax(res,4.0); if (res>14.0) res=14.0;
    NSInteger resolution=(NSInteger)round(res); // fcvtas, ties away from zero
    if (![NSThread isMainThread])
        return AxsHomeBackdropGlassTestNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution,scope==2);
    if (!AxsHomeBackdropGlassTestNative_MeshCache) {
        AxsHomeBackdropGlassTestNative_MeshCache=[NSCache new]; AxsHomeBackdropGlassTestNative_MeshCache.countLimit=128;
    }
    NSString *key=[[NSString stringWithFormat:@"%.1fx%.1f@%.1f#%.3f/%.3f/%.3f/%ld",
        round(size.width+size.width)*0.5,round(size.height+size.height)*0.5,
        round(radius+radius)*0.5,strength,edge,outer,(long)resolution]
        stringByAppendingFormat:@"/native:%d",scope==2];
    id mesh=[AxsHomeBackdropGlassTestNative_MeshCache objectForKey:key];
    if (!mesh) {
        mesh=AxsHomeBackdropGlassTestNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution,scope==2);
        if (mesh) [AxsHomeBackdropGlassTestNative_MeshCache setObject:mesh forKey:key];
    }
    return mesh;
}

// 0x1ba6c, called by once thunk 0x5e208: original 32^3 LUTs.
static void AxsHomeBackdropGlassTestNative_GlassPrepareLUT(void) {
    dispatch_once(&AxsHomeBackdropGlassTestNative_LUTOnce, ^{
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
            id filter=AxsHomeBackdropGlassTestNative_GlassFilter(@"lut"); AxsHomeBackdropGlassTestNative_GlassSet(filter,@"inputValues",values);
            if (variant==0) AxsHomeBackdropGlassTestNative_LightLUT=filter;
            else AxsHomeBackdropGlassTestNative_DarkLUT=filter;
        }
    });
}


static BOOL AxsHomeBackdropGlassTestNativeAttachedMeshMatches(id attached,id expected) {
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

static BOOL AxsHomeBackdropGlassTestNativeFilterStructure(CALayer *layer,BOOL needsMatrix,double expectedRadius) {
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

@interface AxsHomeBackdropGlassTestNativeView (AxsHomeBackdropGlassTestSearchInitialization)
- (instancetype)initWithFrame:(CGRect)frame axs_homeBackdropOriginalSearchLifecycle:(BOOL)search widgetLifecycle:(BOOL)widget;
@end

@implementation AxsHomeBackdropGlassTestNativeView
+ (nullable instancetype)axs_homeBackdropCreateWithFrame:(CGRect)frame {
    if (![NSThread isMainThread]) return nil;
    @try { return [[self alloc] initWithFrame:frame]; }
    @catch (NSException *exception) { (void)exception; return nil; }
}
+ (nullable instancetype)axs_homeBackdropCreateSearchWithFrame:(CGRect)frame {
    @try { return [[self alloc] initWithFrame:frame axs_homeBackdropOriginalSearchLifecycle:YES widgetLifecycle:NO]; }
    @catch (NSException *exception) { (void)exception; return nil; }
}
+ (nullable instancetype)axs_homeBackdropCreateWidgetWithFrame:(CGRect)frame {
    if (!NSThread.isMainThread) return nil;
    @try { return [[self alloc] initWithFrame:frame axs_homeBackdropOriginalSearchLifecycle:NO widgetLifecycle:YES]; }
    @catch (NSException *exception) { (void)exception; return nil; }
}
@synthesize AxsHomeBackdropGlassTestNative_contentView=_AxsHomeBackdropGlassTestNative_contentView, AxsHomeBackdropGlassTestNative_manualBackdropView=_AxsHomeBackdropGlassTestNative_manualBackdropView;
@synthesize AxsHomeBackdropGlassTestNative_backdropLayer=_AxsHomeBackdropGlassTestNative_backdropLayer, AxsHomeBackdropGlassTestNative_shadowView=_AxsHomeBackdropGlassTestNative_shadowView, AxsHomeBackdropGlassTestNative_foregroundView=_AxsHomeBackdropGlassTestNative_foregroundView;
@synthesize AxsHomeBackdropGlassTestNative_directionalBorderLayer=_AxsHomeBackdropGlassTestNative_directionalBorderLayer, AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer=_AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer;
@synthesize AxsHomeBackdropGlassTestNative_cachedShellPrepared=_AxsHomeBackdropGlassTestNative_cachedShellPrepared, AxsHomeBackdropGlassTestNative_cachedCornerRadius=_AxsHomeBackdropGlassTestNative_cachedCornerRadius, AxsHomeBackdropGlassTestNative_cachedIsDark=_AxsHomeBackdropGlassTestNative_cachedIsDark;
@synthesize AxsHomeBackdropGlassTestNative_cachedStyle=_AxsHomeBackdropGlassTestNative_cachedStyle, AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop=_AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop;
@synthesize AxsHomeBackdropGlassTestNative_cachedMeshEnabled=_AxsHomeBackdropGlassTestNative_cachedMeshEnabled, AxsHomeBackdropGlassTestNative_cachedMeshSize=_AxsHomeBackdropGlassTestNative_cachedMeshSize;
@synthesize AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius=_AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius, AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop=_AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop;
@synthesize AxsHomeBackdropGlassTestNative_cachedMeshTransform=_AxsHomeBackdropGlassTestNative_cachedMeshTransform;
@synthesize AxsHomeBackdropGlassTestNative_outerRefractionBackdrop=_AxsHomeBackdropGlassTestNative_outerRefractionBackdrop, AxsHomeBackdropGlassTestNative_outerRefractionMask=_AxsHomeBackdropGlassTestNative_outerRefractionMask;
@synthesize AxsHomeBackdropGlassTestNative_nativeOuterContainer=_AxsHomeBackdropGlassTestNative_nativeOuterContainer, AxsHomeBackdropGlassTestNative_nativeRingShadow=_AxsHomeBackdropGlassTestNative_nativeRingShadow;
@synthesize AxsHomeBackdropGlassTestNative_nativeRingShadowClip=_AxsHomeBackdropGlassTestNative_nativeRingShadowClip, AxsHomeBackdropGlassTestNative_nativeAmbientShadow=_AxsHomeBackdropGlassTestNative_nativeAmbientShadow;
@synthesize AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip=_AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip, AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation=_AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation;
@synthesize AxsHomeBackdropGlassTestNative_nativeEdgeAddition=_AxsHomeBackdropGlassTestNative_nativeEdgeAddition, AxsHomeBackdropGlassTestNative_nativeEdgeDarkening=_AxsHomeBackdropGlassTestNative_nativeEdgeDarkening;
@synthesize AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask=_AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask, AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop=_AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop;
@synthesize AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage=_AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage, AxsHomeBackdropGlassTestNative_nativeInnerMaterial=_AxsHomeBackdropGlassTestNative_nativeInnerMaterial;
@synthesize AxsHomeBackdropGlassTestNative_nativeSourceBackdrop=_AxsHomeBackdropGlassTestNative_nativeSourceBackdrop, AxsHomeBackdropGlassTestNative_nativeFillExtreme=_AxsHomeBackdropGlassTestNative_nativeFillExtreme, AxsHomeBackdropGlassTestNative_nativeFillNormal=_AxsHomeBackdropGlassTestNative_nativeFillNormal;
@synthesize AxsHomeBackdropGlassTestNative_outerRefractionSize=_AxsHomeBackdropGlassTestNative_outerRefractionSize, AxsHomeBackdropGlassTestNative_outerRefractionRadius=_AxsHomeBackdropGlassTestNative_outerRefractionRadius;
@synthesize AxsHomeBackdropGlassTestNative_outerRefractionScale=_AxsHomeBackdropGlassTestNative_outerRefractionScale, AxsHomeBackdropGlassTestNative_outerRefractionIsDark=_AxsHomeBackdropGlassTestNative_outerRefractionIsDark;
@synthesize AxsHomeBackdropGlassTestNative_cachedFillColorSignature=_AxsHomeBackdropGlassTestNative_cachedFillColorSignature, AxsHomeBackdropGlassTestNative_cachedShellEnabled=_AxsHomeBackdropGlassTestNative_cachedShellEnabled;
@synthesize AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable=_AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable, AxsHomeBackdropGlassTestNative_loggedMeshUnavailable=_AxsHomeBackdropGlassTestNative_loggedMeshUnavailable;
@synthesize AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed=_AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed, AxsHomeBackdropGlassTestNative_meshEnabled=_AxsHomeBackdropGlassTestNative_meshEnabled;
@synthesize AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=_AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences, AxsHomeBackdropGlassTestNative_usesTabBarPreferences=_AxsHomeBackdropGlassTestNative_usesTabBarPreferences;
@synthesize glassFillColorOverride=_glassFillColorOverride, blurRadiusOverride=_blurRadiusOverride;
@synthesize refractionStrengthOverride=_refractionStrengthOverride, refractionHeightOverride=_refractionHeightOverride;
@synthesize backdropColorMatrixOverride=_backdropColorMatrixOverride, AxsHomeBackdropGlassTestNative_glassShellEnabled=_AxsHomeBackdropGlassTestNative_glassShellEnabled;
@synthesize AxsHomeBackdropGlassTestNative_directionalBorderEnabled=_AxsHomeBackdropGlassTestNative_directionalBorderEnabled;

// 0x12b94. Gate failure (including backdrop allocation failure) returns nil.
- (instancetype)initWithFrame:(CGRect)frame {
    return [self initWithFrame:frame axs_homeBackdropOriginalSearchLifecycle:NO widgetLifecycle:NO];
}
- (instancetype)initWithFrame:(CGRect)frame axs_homeBackdropOriginalSearchLifecycle:(BOOL)search widgetLifecycle:(BOOL)widget {
    if (!search && !widget && (![NSThread isMainThread] || !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        !isfinite(frame.origin.x) || !isfinite(frame.origin.y) || frame.size.width<0 || frame.size.height<0)) return nil;
    self=[super initWithFrame:frame];
    if (!self || !NSClassFromString(@"CABackdropLayer") || !NSClassFromString(@"CAFilter") ||
        !NSSelectorFromString(@"filterWithName:") || !NSClassFromString(@"CAMutableMeshTransform") ||
        !NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:")) return nil;
    if (search) objc_setAssociatedObject(self,&AxsHomeBackdropGlassTestNativeOriginalSearchLifecycleKey,
                                       @YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (widget) objc_setAssociatedObject(self,&AxsHomeBackdropGlassTestNativeOriginalWidgetLifecycleKey,
                                       @YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.userInteractionEnabled=NO; self.backgroundColor=UIColor.clearColor;
    self.opaque=NO; self.clipsToBounds=NO; self.AxsHomeBackdropGlassTestNative_meshEnabled=YES; self.AxsHomeBackdropGlassTestNative_glassShellEnabled=YES;
    self.AxsHomeBackdropGlassTestNative_contentView=[[UIView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestNative_contentView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestNative_contentView.opaque=NO; self.AxsHomeBackdropGlassTestNative_contentView.clipsToBounds=YES;
    [self addSubview:self.AxsHomeBackdropGlassTestNative_contentView];
    self.AxsHomeBackdropGlassTestNative_manualBackdropView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestNative_manualBackdropView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestNative_manualBackdropView.contentMode=UIViewContentModeScaleToFill;
    self.AxsHomeBackdropGlassTestNative_manualBackdropView.hidden=YES; [self.AxsHomeBackdropGlassTestNative_contentView addSubview:self.AxsHomeBackdropGlassTestNative_manualBackdropView];
    self.AxsHomeBackdropGlassTestNative_backdropLayer=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop(); // helper 0x13238
    if (!self.AxsHomeBackdropGlassTestNative_backdropLayer) return nil;
    [self.AxsHomeBackdropGlassTestNative_contentView.layer addSublayer:self.AxsHomeBackdropGlassTestNative_backdropLayer];
    self.AxsHomeBackdropGlassTestNative_foregroundView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestNative_foregroundView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestNative_foregroundView.opaque=NO;
    [self addSubview:self.AxsHomeBackdropGlassTestNative_foregroundView];
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer=[CAGradientLayer layer];
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.startPoint=CGPointMake(0,0); self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.endPoint=CGPointMake(1,1);
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.locations=@[@0.0,@0.18,@0.42,@0.58,@0.82,@1.0];
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer=[CALayer layer];
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.borderColor=UIColor.whiteColor.CGColor;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.borderWidth=0.65;
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.mask=self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer;
    [self.AxsHomeBackdropGlassTestNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestNative_directionalBorderLayer];
    self.AxsHomeBackdropGlassTestNative_directionalBorderEnabled=YES;
    [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:0];
    if (!search && !widget) {
        // The ordinary initializer retains its strict filter + mesh probe unchanged.
        if (!_AxsHomeBackdropGlassTestNative_filtersConfigured || !AxsHomeBackdropGlassTestNativeFilterStructure(self.AxsHomeBackdropGlassTestNative_backdropLayer,YES,2.0)) return nil;
        if (!AxsHomeBackdropGlassTestNative_GlassFilter(@"colorMatrix")) return nil;
        id probe=AxsHomeBackdropGlassTestNativeCreateMesh(8,8,4,20,12,2,12,NO);
        if (!probe || !AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",probe)) return nil;
        @try {
            id attached=[self.AxsHomeBackdropGlassTestNative_backdropLayer valueForKey:@"meshTransform"];
            if (!AxsHomeBackdropGlassTestNativeAttachedMeshMatches(attached,probe)) return nil;
        } @catch (NSException *exception) { (void)exception; return nil; }
        if (!AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",nil)) return nil;
        self.layer.hidden=YES; // Ordinary lifecycle waits for a structurally ready update.
    }
    if (widget) self.layer.hidden=YES; // Widget first install stays fail-closed until ready.

    // No preference IO, registry, Darwin notification or external lifecycle ownership.
    return self;
}
// 0x13270
- (UIColor *)AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor { return self.glassFillColorOverride ?: [UIColor colorWithWhite:0 alpha:0]; }
// 0x132e8: equal quantized signatures leave the ORIGINAL object in place.
- (void)setGlassFillColorOverride:(UIColor *)color {
    if (![AxsHomeBackdropGlassTestNative_GlassColorSignature(_glassFillColorOverride) isEqualToString:AxsHomeBackdropGlassTestNative_GlassColorSignature(color)]) {
        _glassFillColorOverride=color; self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=NO;
    }
}
// 0x13480
- (void)setAxsHomeBackdropGlassTestNative_glassShellEnabled:(BOOL)value {
    if (_AxsHomeBackdropGlassTestNative_glassShellEnabled==value) return;
    _AxsHomeBackdropGlassTestNative_glassShellEnabled=value; self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=NO;
}
// 0x134a8: does not short-circuit equal values.
- (void)setAxsHomeBackdropGlassTestNative_directionalBorderEnabled:(BOOL)value {
    _AxsHomeBackdropGlassTestNative_directionalBorderEnabled=value; self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.hidden=!value;
}
// 0x13504: lock-screen scope wins if both bits were written directly.
- (NSInteger)AxsHomeBackdropGlassTestNative_cc_preferenceScope { return self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences ? 1 : self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences ? 2 : 0; }
// 0x13548 / 0x135b8: mutually exclusive only when switching ON.
- (void)setAxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences:(BOOL)value {
    if (_AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences==value) return;
    _AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=value; if (value) _AxsHomeBackdropGlassTestNative_usesTabBarPreferences=NO;
    [self AxsHomeBackdropGlassTestNative_cc_applyBackdropBlurRadius]; [self AxsHomeBackdropGlassTestNative_cc_applyGlassRefractionStrength];
}
- (void)setAxsHomeBackdropGlassTestNative_usesTabBarPreferences:(BOOL)value {
    if (_AxsHomeBackdropGlassTestNative_usesTabBarPreferences==value) return;
    _AxsHomeBackdropGlassTestNative_usesTabBarPreferences=value; if (value) _AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=NO;
    [self AxsHomeBackdropGlassTestNative_cc_applyBackdropBlurRadius]; [self AxsHomeBackdropGlassTestNative_cc_applyGlassRefractionStrength];
}
// 0x13628
- (void)AxsHomeBackdropGlassTestNative_cc_applyBackdropBlurRadius {
    double radius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsHomeBackdropGlassTestNative_GlassBlur(self.AxsHomeBackdropGlassTestNative_cachedStyle,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    AxsHomeBackdropGlassTestNative_GlassSetBlur(self.AxsHomeBackdropGlassTestNative_backdropLayer,@(radius));
}
// 0x13844: only reapply an already enabled cached mesh, no cache-size mutation.
- (void)AxsHomeBackdropGlassTestNative_cc_applyGlassRefractionStrength {
    if (!self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled) return;
    CGSize size=self.bounds.size;
    if (!AxsHomeBackdropGlassTestNative_GlassDimension(size.width) || !AxsHomeBackdropGlassTestNative_GlassDimension(size.height)) return;
    self.AxsHomeBackdropGlassTestNative_cachedMeshTransform=AxsHomeBackdropGlassTestNative_GlassMesh(size,self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,
                                     self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    if (self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop)
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_manualBackdropView.layer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
    else AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
}
// 0x13e80
- (void)AxsHomeBackdropGlassTestNative_cc_applyGlassFillAppearance {
    if (!self.AxsHomeBackdropGlassTestNative_cachedShellPrepared) return;
    self.AxsHomeBackdropGlassTestNative_foregroundView.image=self.AxsHomeBackdropGlassTestNative_glassShellEnabled ?
        AxsHomeBackdropGlassTestNative_GlassFillImage(self.AxsHomeBackdropGlassTestNative_cachedCornerRadius*2.0,[self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor]) : nil;
}
// 0x140a8. The tab-bar/no-strength-override case suppresses only visibility.
- (void)AxsHomeBackdropGlassTestNative_cc_updateDirectionalLensBorderForBounds:(CGRect)bounds cornerRadius:(double)radius
                                   cornerCurve:(NSString *)curve maskedCorners:(NSUInteger)corners isDark:(BOOL)dark {
    BOOL native=self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences && !self.refractionStrengthOverride;
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.hidden=!self.AxsHomeBackdropGlassTestNative_directionalBorderEnabled || native;
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.frame=bounds; self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.frame=bounds;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.borderWidth=0.65;
    double width=CGRectGetWidth(bounds),height=CGRectGetHeight(bounds);
    double limit=(width<height ? width : height)*0.5;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.cornerRadius=fmax(radius<limit ? radius : limit,0.0);
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.cornerCurve=curve ?: kCACornerCurveCircular;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.maskedCorners=corners;
    double a=dark?0.62:0.82,b=dark?0.34:0.48,c=dark?0.015:0.025;
    UIColor *ca=[UIColor colorWithWhite:1 alpha:a],*cb=[UIColor colorWithWhite:1 alpha:b],*cc=[UIColor colorWithWhite:1 alpha:c];
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.colors=@[(__bridge id)ca.CGColor,(__bridge id)cb.CGColor,(__bridge id)cc.CGColor,
        (__bridge id)cc.CGColor,(__bridge id)cb.CGColor,(__bridge id)ca.CGColor];
}
// 0x144c0..0x16db8, v60@0:8B16{CGRect={CGPoint=dd}{CGSize=dd}}20d52.
// AAPCS64: x0=self, x1=_cmd, w2=BOOL, d0..d3=CGRect, d4=radius.
// Only AxsHomeBackdropGlassTestNative_GlassSet catches KVC exceptions; all other exceptions propagate.
- (void)AxsHomeBackdropGlassTestNative_cc_updateNativeOuterRefraction:(BOOL)enabled bounds:(CGRect)bounds radius:(double)radius {
    // 0x14674..0x149d0: dismantle outer layers even if inner never existed.
    if ((enabled&1)==0) {
        [self.AxsHomeBackdropGlassTestNative_nativeOuterContainer removeFromSuperlayer];
        self.AxsHomeBackdropGlassTestNative_nativeOuterContainer=nil;
        self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop=nil; self.AxsHomeBackdropGlassTestNative_outerRefractionMask=nil;
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"groupName",nil);
        if (!self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial) return;
        [self.AxsHomeBackdropGlassTestNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestNative_backdropLayer atIndex:0];
        [self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial removeFromSuperlayer]; self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial=nil;
        self.AxsHomeBackdropGlassTestNative_nativeFillExtreme=nil; self.AxsHomeBackdropGlassTestNative_nativeFillNormal=nil;
        [self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop removeFromSuperlayer]; self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop=nil;
        [self.AxsHomeBackdropGlassTestNative_nativeRingShadow removeFromSuperlayer]; self.AxsHomeBackdropGlassTestNative_nativeRingShadow=nil;
        self.AxsHomeBackdropGlassTestNative_nativeRingShadowClip=nil;
        [self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow removeFromSuperlayer]; self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow=nil;
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip=nil;
        [self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation removeFromSuperlayer];
        [self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition removeFromSuperlayer];
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation=nil; self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition=nil;
        [self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening removeFromSuperlayer]; self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening=nil;
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask=nil; self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop=nil;
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage=nil;
        self.layer.shadowOpacity=0.0f; self.layer.shadowPath=NULL;
        self.AxsHomeBackdropGlassTestNative_contentView.layer.filters=nil;
        [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
        return;
    }
    // 0x14520..0x14670 / 0x149d4..0x15c44: one-time native layer tree.
    if (!self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial) {
        self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop();
        NSString *group=[NSString stringWithFormat:@"AxsHomeBackdropGlassTestNativeTab-%p",self];
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop,@"groupName",group);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop,@"scale",@0.5);
        id sourceBlur=AxsHomeBackdropGlassTestNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestNative_GlassSet(sourceBlur,@"inputRadius",@0.0);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop,@"filters",sourceBlur ? @[sourceBlur] : @[]);
        [self.AxsHomeBackdropGlassTestNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop atIndex:0];
        self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial=[CALayer layer];
        [self.AxsHomeBackdropGlassTestNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial above:self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop];
        [self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial addSublayer:self.AxsHomeBackdropGlassTestNative_backdropLayer];
        self.AxsHomeBackdropGlassTestNative_nativeFillExtreme=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop();
        self.AxsHomeBackdropGlassTestNative_nativeFillNormal=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop();
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"groupName",group);
        // Keep the original array literal/fast enumeration (nil is not skipped).
        for (CALayer *fill in @[self.AxsHomeBackdropGlassTestNative_nativeFillExtreme,self.AxsHomeBackdropGlassTestNative_nativeFillNormal]) {
            id blur=AxsHomeBackdropGlassTestNative_GlassFilter(@"gaussianBlur");
            double scale=self.window.screen.scale;
            if (scale==0.0) scale=UIScreen.mainScreen.scale;
            AxsHomeBackdropGlassTestNative_GlassSet(blur,@"inputRadius",@(8.0/(scale*3.4641016151377544)));
            AxsHomeBackdropGlassTestNative_GlassSet(blur,@"inputNormalizeEdges",@YES);
            AxsHomeBackdropGlassTestNative_GlassSet(fill,@"filters",blur ? @[blur] : @[]);
            AxsHomeBackdropGlassTestNative_GlassSet(fill,@"scale",@0.5); AxsHomeBackdropGlassTestNative_GlassSet(fill,@"groupName",group);
            [self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial addSublayer:fill];
        }
        self.AxsHomeBackdropGlassTestNative_nativeFillExtreme.opacity=0.9f; self.AxsHomeBackdropGlassTestNative_nativeFillNormal.opacity=0.5f;
        self.AxsHomeBackdropGlassTestNative_nativeRingShadow=[CALayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeRingShadow.shadowColor=UIColor.blackColor.CGColor;
        self.AxsHomeBackdropGlassTestNative_nativeRingShadow.shadowOpacity=0.06f;
        self.AxsHomeBackdropGlassTestNative_nativeRingShadow.shadowRadius=5.0;
        self.AxsHomeBackdropGlassTestNative_nativeRingShadow.shadowOffset=CGSizeMake(0.0,8.0);
        self.AxsHomeBackdropGlassTestNative_nativeRingShadowClip=[CAShapeLayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeRingShadowClip.fillColor=UIColor.whiteColor.CGColor;
        self.AxsHomeBackdropGlassTestNative_nativeRingShadow.mask=self.AxsHomeBackdropGlassTestNative_nativeRingShadowClip;
        [self.AxsHomeBackdropGlassTestNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestNative_nativeRingShadow];
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow=[CALayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow.shadowColor=UIColor.blackColor.CGColor;
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow.shadowOpacity=0.04f;
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow.shadowRadius=4.0;
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow.shadowOffset=CGSizeMake(0.0,8.0);
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip=[CAShapeLayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip.fillColor=UIColor.whiteColor.CGColor;
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip.fillRule=kCAFillRuleEvenOdd;
        self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow.mask=self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip;
        [self.AxsHomeBackdropGlassTestNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow];
        // 0x152c8..0x152d0: CMN #1 means token != -1, NOT token != 1.
        // 0x16dac calls the once thunk and branches back to 0x152d4.
        if (AxsHomeBackdropGlassTestNative_AssetsOnce!=(dispatch_once_t)-1)
            AxsHomeBackdropGlassTestNative_GlassPrepareNativeRefractionAssets();
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening=[CALayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop();
        id darkBlur=AxsHomeBackdropGlassTestNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestNative_GlassSet(darkBlur,@"inputRadius",@0);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop,@"filters",darkBlur ? @[darkBlur] : @[]);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop,@"scale",@1.0);
        [self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening addSublayer:self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop];
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask=[CALayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask.contents=(__bridge id)AxsHomeBackdropGlassTestNative_EdgeDarkeningImage.CGImage;
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask.contentsScale=3.0;
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask.contentsCenter=CGRectMake(0.171875,0.0,0.65625,1.0);
        self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening.mask=self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask;
        id curves=AxsHomeBackdropGlassTestNative_GlassFilter(@"curves");
        NSArray *curveValues=@[@0,@0.03333333333333333,@0.26666666666666666,@0.7];
        for (NSString *channel in @[@"inputRedValues",@"inputGreenValues",@"inputBlueValues"])
            AxsHomeBackdropGlassTestNative_GlassSet(curves,channel,curveValues);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening,@"filters",curves ? @[curves] : @[]);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening,@"scale",@1.0);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening,@"allowsInPlaceFiltering",@NO);
        [self.AxsHomeBackdropGlassTestNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening];
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation=[CALayer layer]; self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition=[CALayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation.backgroundColor=UIColor.blackColor.CGColor;
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop();
        id additionBlur=AxsHomeBackdropGlassTestNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestNative_GlassSet(additionBlur,@"inputRadius",@0);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage,@"filters",additionBlur ? @[additionBlur] : @[]);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage,@"scale",@1.0);
        [self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition addSublayer:self.AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage];
        CALayer *attenuationMask=[CALayer layer],*additionMask=[CALayer layer];
        attenuationMask.contents=(__bridge id)AxsHomeBackdropGlassTestNative_EdgeAttenuationImage.CGImage;
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation.mask=attenuationMask;
        additionMask.contents=(__bridge id)AxsHomeBackdropGlassTestNative_EdgeAdditionImage.CGImage;
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition.mask=additionMask;
        id matrix=AxsHomeBackdropGlassTestNative_GlassFilter(@"colorMatrix");
        const float values[20]={1,0,0,0,0.25,0,1,0,0,0.25,0,0,1,0,0.25,0,0,0,1,0};
        AxsHomeBackdropGlassTestNative_GlassSet(matrix,@"inputColorMatrix",[NSValue valueWithBytes:values
            objCType:"{CAColorMatrix=ffffffffffffffffffff}"]);
        self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition.filters=matrix ? @[matrix] : @[];
        for (CALayer *edge in @[self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation,self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition]) {
            edge.mask.contentsScale=3.0;
            edge.mask.contentsCenter=CGRectMake(0.171875,0.0,0.65625,1.0);
            [self.AxsHomeBackdropGlassTestNative_foregroundView.layer addSublayer:edge];
        }
        [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
    }
    // 0x15c48..0x15dd8: always update these frames and extreme blend mode,
    // even when the later size/radius/scale cache permits an early return.
    self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial.frame=bounds; self.AxsHomeBackdropGlassTestNative_nativeSourceBackdrop.frame=bounds;
    self.AxsHomeBackdropGlassTestNative_nativeFillExtreme.frame=bounds; self.AxsHomeBackdropGlassTestNative_nativeFillNormal.frame=bounds;
    BOOL dark=self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    self.AxsHomeBackdropGlassTestNative_nativeFillExtreme.compositingFilter=dark ? @"darkenBlendMode" : @"lightenBlendMode";
    double scale=self.window.screen.scale;
    if (scale==0.0) scale=UIScreen.mainScreen.scale;
    BOOL hadOuter=self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop!=nil;
    BOOL refreshFilters=!hadOuter;
    if (hadOuter) refreshFilters=(self.AxsHomeBackdropGlassTestNative_outerRefractionIsDark!=dark);
    else {
        // 0x15e14..0x160e8: only this failed allocation exits early.
        self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop();
        if (!self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop) return;
        self.AxsHomeBackdropGlassTestNative_nativeOuterContainer=[CALayer layer]; self.AxsHomeBackdropGlassTestNative_outerRefractionMask=[CALayer layer];
        self.AxsHomeBackdropGlassTestNative_nativeOuterContainer.mask=self.AxsHomeBackdropGlassTestNative_outerRefractionMask;
        [self.AxsHomeBackdropGlassTestNative_nativeOuterContainer addSublayer:self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop];
        NSString *group=[NSString stringWithFormat:@"AxsHomeBackdropGlassTestNativeTab-%p",self];
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"groupName",group);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop,@"groupName",group);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop,@"scale",@0.5);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop,@"marginWidth",@20.0);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop,@"ignoresScreenClip",@YES);
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop,@"allowsInPlaceFiltering",@NO);
        [self.AxsHomeBackdropGlassTestNative_contentView.layer insertSublayer:self.AxsHomeBackdropGlassTestNative_nativeOuterContainer above:self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial];
    }
    if (refreshFilters) { // 0x160ec..0x161c8
        id blur=AxsHomeBackdropGlassTestNative_GlassFilter(@"gaussianBlur");
        AxsHomeBackdropGlassTestNative_GlassSet(blur,@"inputRadius",@(5.0/(scale*3.4641016151377544)));
        NSMutableArray *filters=[NSMutableArray array];
        if (blur) [filters addObject:blur];
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop,@"filters",filters);
        self.AxsHomeBackdropGlassTestNative_outerRefractionIsDark=dark;
    }
    // 0x161cc..0x16214: size is exact; radius tolerance is STRICT < .01.
    if (hadOuter) {
        CGSize previous=self.AxsHomeBackdropGlassTestNative_outerRefractionSize;
        if (bounds.size.width==previous.width && bounds.size.height==previous.height &&
            fabs(radius-self.AxsHomeBackdropGlassTestNative_outerRefractionRadius)<0.01 && scale==self.AxsHomeBackdropGlassTestNative_outerRefractionScale)
            return;
    }
    // 0x16218..0x1663c: retain the original nonzero CGRect origins.
    self.AxsHomeBackdropGlassTestNative_nativeOuterContainer.frame=bounds;
    self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsHomeBackdropGlassTestNative_nativeEdgeAdditionImage.frame=self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition.bounds;
    self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation.mask.frame=self.AxsHomeBackdropGlassTestNative_nativeEdgeAttenuation.bounds;
    self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition.mask.frame=self.AxsHomeBackdropGlassTestNative_nativeEdgeAddition.bounds;
    self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening.frame=CGRectInset(bounds,-2.0,-2.0);
    self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkMask.frame=self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening.bounds;
    self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkBackdrop.frame=self.AxsHomeBackdropGlassTestNative_nativeEdgeDarkening.bounds;
    self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop.frame=CGRectInset(bounds,-20.0,-20.0);
    self.AxsHomeBackdropGlassTestNative_outerRefractionMask.frame=bounds; self.AxsHomeBackdropGlassTestNative_outerRefractionMask.contentsScale=scale;
    { // 0x16640..0x167f8: allocation failure writes nil contents, then continues.
        UIImage *mask=AxsHomeBackdropGlassTestNative_GlassNativeOuterMask(bounds.size,radius,scale);
        self.AxsHomeBackdropGlassTestNative_outerRefractionMask.contents=(__bridge id)mask.CGImage;
    }
    // 0x167fc..0x1697c: shared rounded path, ring stroke cap/join both round.
    UIBezierPath *rounded=[UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:radius];
    self.AxsHomeBackdropGlassTestNative_nativeRingShadow.frame=bounds; self.AxsHomeBackdropGlassTestNative_nativeRingShadowClip.frame=bounds;
    self.AxsHomeBackdropGlassTestNative_nativeRingShadowClip.path=rounded.CGPath;
    CGPathRef stroke=CGPathCreateCopyByStrokingPath(rounded.CGPath,NULL,4.0,
        kCGLineCapRound,kCGLineJoinRound,0.0);
    self.AxsHomeBackdropGlassTestNative_nativeRingShadow.shadowPath=stroke;
    CGPathRelease(stroke);
    self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow.frame=bounds; self.AxsHomeBackdropGlassTestNative_nativeAmbientShadow.shadowPath=rounded.CGPath;
    // 0x16980..0x16a98: even-odd ambient mask is rect minus rounded inset.
    self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip.frame=CGRectInset(bounds,-24.0,-24.0);
    UIBezierPath *ambient=[UIBezierPath bezierPathWithRect:self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip.bounds];
    [ambient appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectOffset(bounds,24.0,24.0)
        cornerRadius:radius]];
    self.AxsHomeBackdropGlassTestNative_nativeAmbientShadowClip.path=ambient.CGPath;
    // 0x16a9c..0x16d24: hold the receiver across factory invocation; do not
    // catch exceptions, substitute a mesh, or skip the nil mesh KVC write.
    CALayer *outer=self.AxsHomeBackdropGlassTestNative_outerRefractionBackdrop;
    id mesh=AxsHomeBackdropGlassTestNative_GlassNativeOuterMesh(bounds.size,radius);
    AxsHomeBackdropGlassTestNative_GlassSet(outer,@"meshTransform",mesh);
    self.AxsHomeBackdropGlassTestNative_outerRefractionSize=bounds.size; self.AxsHomeBackdropGlassTestNative_outerRefractionRadius=radius;
    self.AxsHomeBackdropGlassTestNative_outerRefractionScale=scale;
}

// 0x17040. Original class has NO layoutSubviews implementation.
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    if (self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences && self.AxsHomeBackdropGlassTestNative_backdropLayer &&
        previous.userInterfaceStyle!=self.traitCollection.userInterfaceStyle &&
        self.bounds.size.width>1.0 && self.bounds.size.height>1.0)
        [self AxsHomeBackdropGlassTestNative_updateForHostView:self preferredStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
}
// 0x17168 / 0x171f0. nil-to-nil still enters: messaging nil isEqual: returns NO.
- (void)setBlurRadiusOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_blurRadiusOverride isEqual:value]) return;
    _blurRadiusOverride=value; [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
}
- (void)setBackdropColorMatrixOverride:(NSArray *)value {
    if (value && (![value isKindOfClass:NSArray.class] || value.count!=20)) return;
    for (id number in value) if (![number isKindOfClass:NSNumber.class] || !isfinite([number doubleValue])) return;
    if ([_backdropColorMatrixOverride isEqual:value]) return;
    _backdropColorMatrixOverride=[value copy]; [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
}
// 0x17280 / 0x17310. Do not invent immediate mesh regeneration here.
- (void)setRefractionHeightOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionHeightOverride isEqual:value]) return;
    _refractionHeightOverride=value; self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero;
    if (!AxsHomeBackdropGlassTestNativeUsesOriginalSearchLifecycle(self) &&
        !AxsHomeBackdropGlassTestNativeUsesOriginalWidgetLifecycle(self)) self.layer.hidden=YES;
    [self setNeedsLayout];
}
- (void)setRefractionStrengthOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionStrengthOverride isEqual:value]) return;
    _refractionStrengthOverride=value; self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero;
    if (!AxsHomeBackdropGlassTestNativeUsesOriginalSearchLifecycle(self) &&
        !AxsHomeBackdropGlassTestNativeUsesOriginalWidgetLifecycle(self)) self.layer.hidden=YES;
    [self setNeedsLayout];
}
// 0x173a0. Original raw double tables: 0x6da90/0x6db30/0x6dbd0.
- (void)AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:(NSInteger)style {
    _AxsHomeBackdropGlassTestNative_filtersConfigured=NO;
    static const double darkMatrix[20]={1.23622,-0.2146564,-0.0215636,0,0.125,-0.0637731,1.0854616,-0.0216885,0,0.125,-0.0638473,-0.2144927,1.27834,0,0.125,0,0,0,1,0};
    static const double lightMatrix[20]={0.8630544,-0.3262024,-0.032852,0,0.52,-0.0969405,0.6338847,-0.0329442,0,0.52,-0.0969953,-0.3260815,0.9270768,0,0.52,0,0,0,1,0};
    static const double normalMatrix[20]={1.420862,-0.382345,-0.038517,0,0,-0.113621,1.152207,-0.038586,0,0,-0.11369,-0.382207,1.495897,0,0,0,0,0,1,0};
    id gaussian=AxsHomeBackdropGlassTestNative_GlassFilter(@"gaussianBlur"); if (!gaussian) return;
    NSNumber *override=self.blurRadiusOverride;
    AxsHomeBackdropGlassTestNative_GlassSet(gaussian,@"inputRadius",override ?: @(AxsHomeBackdropGlassTestNative_GlassBlur(style,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestNative_configurationNumbers)));
    if (self.backdropColorMatrixOverride.count==20) AxsHomeBackdropGlassTestNative_GlassSet(gaussian,@"inputNormalizeEdges",@YES);
    NSMutableArray *filters=[NSMutableArray array];
    BOOL native=self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences && !self.refractionStrengthOverride && self.backdropColorMatrixOverride.count!=20;
    if (style==0 || self.backdropColorMatrixOverride.count==20 || native) {
        id matrix=AxsHomeBackdropGlassTestNative_GlassFilter(@"colorMatrix");
        if (matrix) {
            BOOL dark=self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
            const double *defaults=native ? (dark?darkMatrix:lightMatrix) : normalMatrix;
            float values[20];
            for (NSUInteger i=0;i<20;i++)
                values[i]=(float)(self.backdropColorMatrixOverride.count==20 ?
                    [self.backdropColorMatrixOverride[i] doubleValue] : defaults[i]);
            NSValue *value=[NSValue valueWithBytes:values objCType:"{CAColorMatrix=ffffffffffffffffffff}"];
            AxsHomeBackdropGlassTestNative_GlassSet(matrix,@"inputColorMatrix",value); AxsHomeBackdropGlassTestNative_GlassSet(matrix,@"inputBackdropAware",@YES);
            if (native && self.AxsHomeBackdropGlassTestNative_nativeInnerMaterial) {
                AxsHomeBackdropGlassTestNative_GlassPrepareLUT(); id lut=dark?AxsHomeBackdropGlassTestNative_DarkLUT:AxsHomeBackdropGlassTestNative_LightLUT;
                self.AxsHomeBackdropGlassTestNative_contentView.layer.filters=lut ? @[lut,matrix] : @[matrix];
            } else {
                self.AxsHomeBackdropGlassTestNative_contentView.layer.filters=nil; [filters addObject:matrix];
            }
        }
    }
    if (self.backdropColorMatrixOverride.count==20) [filters insertObject:gaussian atIndex:0];
    else [filters addObject:gaussian];
    _AxsHomeBackdropGlassTestNative_filtersConfigured=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"filters",filters);
    NSNumber *scale=self.backdropColorMatrixOverride.count==20 ? @0.25 :
        !self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences ? @0.4 : self.refractionStrengthOverride ? @1.0 : @0.5;
    _AxsHomeBackdropGlassTestNative_filtersConfigured=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"scale",scale) && _AxsHomeBackdropGlassTestNative_filtersConfigured;
    if (self.backdropColorMatrixOverride.count==20)
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"groupName",[NSString stringWithFormat:@"AxsHomeBackdropGlassTestNativeSelection-%p",self]);
    self.AxsHomeBackdropGlassTestNative_backdropLayer.rasterizationScale=1.0;
}
// 0x17a6c / 0x17a74: real dynamic dispatch, not C forwarding aliases.
- (void)AxsHomeBackdropGlassTestNative_updateForHostView:(UIView *)host { [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:0]; }
- (void)AxsHomeBackdropGlassTestNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style {
    [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:style sourceView:nil];
}
// 0x17a7c. Full IMP control flow; original native callee 0x144c0 is recovered above.
- (void)AxsHomeBackdropGlassTestNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style sourceView:(UIView *)source {
    if (!host || source) return;
    BOOL dark=host.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    double radius=fmax(host.layer.cornerRadius,0.0);
    double width=CGRectGetWidth(self.bounds),height=CGRectGetHeight(self.bounds);
    double limit=(width<height ? width : height)*0.5; // fcsel mi, not fminnm
    radius=radius<limit ? radius : limit;
    CALayer *backdrop=self.AxsHomeBackdropGlassTestNative_backdropLayer; Class backdropClass=NSClassFromString(@"CABackdropLayer");
    BOOL available=backdrop && backdropClass && [backdrop isKindOfClass:backdropClass];
    if (!available && !self.AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable) self.AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable=YES;
    CGRect bounds=self.bounds; CGSize size=bounds.size;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
    self.AxsHomeBackdropGlassTestNative_contentView.frame=bounds; self.AxsHomeBackdropGlassTestNative_contentView.layer.cornerRadius=radius;
    self.AxsHomeBackdropGlassTestNative_contentView.layer.maskedCorners=host.layer.maskedCorners;
    self.AxsHomeBackdropGlassTestNative_contentView.layer.cornerCurve=self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences ? kCACornerCurveCircular :
        host.layer.cornerCurve ?: kCACornerCurveCircular;
    // Integration adaptation of 0x17d94: maintain only our corner animation copies.
    // Source timing/delegate and cancelled/replaced keys must not restart native work.
    CALayer *from=host.layer,*to=self.AxsHomeBackdropGlassTestNative_contentView.layer;
    NSString *prefix=@"AxsHomeBackdropGlassTestNative.cornerRadius.";
    NSMutableSet *wanted=[NSMutableSet set];
    NSMutableDictionary *sourceTokens=objc_getAssociatedObject(from,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey);
    if (![sourceTokens isKindOfClass:NSMutableDictionary.class]) sourceTokens=[NSMutableDictionary dictionary];
    NSMutableDictionary *targetTokens=objc_getAssociatedObject(to,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey);
    if (![targetTokens isKindOfClass:NSMutableDictionary.class]) targetTokens=[NSMutableDictionary dictionary];
    objc_setAssociatedObject(to,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey,targetTokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
    self.AxsHomeBackdropGlassTestNative_backdropLayer.frame=bounds; self.AxsHomeBackdropGlassTestNative_foregroundView.frame=bounds;
    NSString *curve=host.layer.cornerCurve ?: kCACornerCurveCircular;
    [self AxsHomeBackdropGlassTestNative_cc_updateDirectionalLensBorderForBounds:bounds cornerRadius:radius cornerCurve:curve
                                    maskedCorners:host.layer.maskedCorners isDark:dark];
    BOOL manual=source!=nil;
    self.AxsHomeBackdropGlassTestNative_manualBackdropView.hidden=!manual; self.AxsHomeBackdropGlassTestNative_backdropLayer.hidden=manual || !available;
    // Manual sources deliberately unsupported: public facade always supplies nil.
    double blurRadius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsHomeBackdropGlassTestNative_GlassBlur(style,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    if (!manual) {
        if (self.AxsHomeBackdropGlassTestNative_cachedStyle!=style || (self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences && self.AxsHomeBackdropGlassTestNative_cachedIsDark!=dark))
            [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:style];
        else AxsHomeBackdropGlassTestNative_GlassSetBlur(self.AxsHomeBackdropGlassTestNative_backdropLayer,@(blurRadius));
    }
    BOOL shellChanged=!self.AxsHomeBackdropGlassTestNative_cachedShellPrepared || fabs(self.AxsHomeBackdropGlassTestNative_cachedCornerRadius-radius)>0.5 ||
        self.AxsHomeBackdropGlassTestNative_cachedIsDark!=dark || self.AxsHomeBackdropGlassTestNative_cachedStyle!=style || self.AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop!=manual ||
        self.AxsHomeBackdropGlassTestNative_cachedShellEnabled!=self.AxsHomeBackdropGlassTestNative_glassShellEnabled ||
        ![self.AxsHomeBackdropGlassTestNative_cachedFillColorSignature isEqualToString:AxsHomeBackdropGlassTestNative_GlassColorSignature([self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor])];
    if (shellChanged) {
        self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=YES; self.AxsHomeBackdropGlassTestNative_cachedCornerRadius=radius; self.AxsHomeBackdropGlassTestNative_cachedIsDark=dark;
        self.AxsHomeBackdropGlassTestNative_cachedStyle=style; self.AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop=manual; self.AxsHomeBackdropGlassTestNative_cachedShellEnabled=self.AxsHomeBackdropGlassTestNative_glassShellEnabled;
        self.AxsHomeBackdropGlassTestNative_cachedFillColorSignature=AxsHomeBackdropGlassTestNative_GlassColorSignature([self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor]);
        UIColor *color=[self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor];
        self.AxsHomeBackdropGlassTestNative_foregroundView.image=self.AxsHomeBackdropGlassTestNative_glassShellEnabled ? AxsHomeBackdropGlassTestNative_GlassFillImage(radius+radius,color) : nil;
    }
    self.AxsHomeBackdropGlassTestNative_foregroundView.alpha=manual ? 0.34 : available ? 1.0 : style==1 ? 0.18 : 0.32;
    BOOL dimensions=size.width>1.0 && size.height>1.0; // csel le excludes unordered here
    BOOL native=self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences && self.AxsHomeBackdropGlassTestNative_meshEnabled && !self.refractionStrengthOverride && !manual && dimensions;
    // Recovered native IMP is implemented here; public main-scope facade leaves it disabled.
    [self AxsHomeBackdropGlassTestNative_cc_updateNativeOuterRefraction:native bounds:bounds radius:radius];
    BOOL enabled=self.AxsHomeBackdropGlassTestNative_meshEnabled && dimensions;
    CGSize cached=self.AxsHomeBackdropGlassTestNative_cachedMeshSize;
    BOOL meshChanged=self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled!=enabled || cached.width!=size.width || cached.height!=size.height ||
        fabs(self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius-radius)>0.5 || self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop!=manual;
    if (!enabled) {
        if (self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled || self.AxsHomeBackdropGlassTestNative_cachedMeshTransform) {
            CALayer *old=self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop ? self.AxsHomeBackdropGlassTestNative_manualBackdropView.layer : self.AxsHomeBackdropGlassTestNative_backdropLayer;
            AxsHomeBackdropGlassTestNative_GlassSet(old,@"meshTransform",nil);
        }
        self.AxsHomeBackdropGlassTestNative_cachedMeshTransform=nil; self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled=NO;
        self.AxsHomeBackdropGlassTestNative_cachedMeshSize=size; self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius=radius; self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop=manual;
    } else if (meshChanged) {
        self.AxsHomeBackdropGlassTestNative_cachedMeshTransform=AxsHomeBackdropGlassTestNative_GlassMesh(size,radius,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,
            self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
        self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled=YES; self.AxsHomeBackdropGlassTestNative_cachedMeshSize=size;
        self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius=radius; self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop=manual;
        if (!self.AxsHomeBackdropGlassTestNative_cachedMeshTransform) {
            if (!self.AxsHomeBackdropGlassTestNative_loggedMeshUnavailable) self.AxsHomeBackdropGlassTestNative_loggedMeshUnavailable=YES;
        } else {
            BOOL applied=NO;
            if (manual) applied=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_manualBackdropView.layer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
            else if (available) applied=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
            if (!applied && !self.AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed) self.AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed=YES;
        }
    }
    } @finally { [CATransaction commit]; }
}

- (NSDictionary *)AxsHomeBackdropGlassTestNative_configurationNumbers { return _AxsHomeBackdropGlassTestNative_configurationNumbers; }
- (void)setAxsHomeBackdropGlassTestNative_configurationNumbers:(NSDictionary *)value {
    if (value && ![value isKindOfClass:NSDictionary.class]) return;
    NSMutableDictionary *clean=[NSMutableDictionary dictionary];
    for (NSString *key in @[@"blurRadius",@"refractionStrength",@"refractionEdgeDistance",@"refractionOuterEdgeDistance",@"meshCornerResolution"]) {
        id number=value[key];
        if ([number isKindOfClass:NSNumber.class] && isfinite([number doubleValue])) clean[key]=number;
    }
    _AxsHomeBackdropGlassTestNative_configurationNumbers=[clean copy];
    self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero;
    if (!AxsHomeBackdropGlassTestNativeUsesOriginalSearchLifecycle(self) &&
        !AxsHomeBackdropGlassTestNativeUsesOriginalWidgetLifecycle(self)) self.layer.hidden=YES;
    [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
}
- (BOOL)axs_homeBackdropRendererStructurallyValid {
    if (![NSThread isMainThread] || !self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled ||
        self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences || self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences ||
        self.AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop || !self.AxsHomeBackdropGlassTestNative_cachedMeshTransform) return NO;
    CGSize size=self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !CGSizeEqualToSize(size,self.AxsHomeBackdropGlassTestNative_cachedMeshSize)) return NO;
    if (self.AxsHomeBackdropGlassTestNative_contentView.layer.superlayer!=self.layer ||
        self.AxsHomeBackdropGlassTestNative_backdropLayer.superlayer!=self.AxsHomeBackdropGlassTestNative_contentView.layer ||
        ![self.AxsHomeBackdropGlassTestNative_backdropLayer isKindOfClass:NSClassFromString(@"CABackdropLayer")] ||
        self.AxsHomeBackdropGlassTestNative_backdropLayer.hidden) return NO;
    double blur=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue :
        AxsHomeBackdropGlassTestNative_GlassBlur(self.AxsHomeBackdropGlassTestNative_cachedStyle,0,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    if (!AxsHomeBackdropGlassTestNativeFilterStructure(self.AxsHomeBackdropGlassTestNative_backdropLayer,self.AxsHomeBackdropGlassTestNative_cachedStyle==0 || self.backdropColorMatrixOverride.count==20,blur)) return NO;
    @try {
        id mesh=[self.AxsHomeBackdropGlassTestNative_backdropLayer valueForKey:@"meshTransform"];
        return AxsHomeBackdropGlassTestNativeAttachedMeshMatches(mesh,self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
    } @catch (NSException *exception) { (void)exception; return NO; }
}
- (BOOL)axs_homeBackdropNativeReady {
    if (![NSThread isMainThread] || !_AxsHomeBackdropGlassTestNative_filtersConfigured ||
        !self.AxsHomeBackdropGlassTestNative_cachedShellPrepared || !self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled ||
        self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences || self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences ||
        self.AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop || !self.AxsHomeBackdropGlassTestNative_cachedMeshTransform) return NO;
    CGSize size=self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !CGSizeEqualToSize(size,self.AxsHomeBackdropGlassTestNative_cachedMeshSize)) return NO;
    if (self.AxsHomeBackdropGlassTestNative_contentView.layer.superlayer!=self.layer ||
        self.AxsHomeBackdropGlassTestNative_backdropLayer.superlayer!=self.AxsHomeBackdropGlassTestNative_contentView.layer ||
        ![self.AxsHomeBackdropGlassTestNative_backdropLayer isKindOfClass:NSClassFromString(@"CABackdropLayer")]) return NO;
    double blur=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue :
        AxsHomeBackdropGlassTestNative_GlassBlur(self.AxsHomeBackdropGlassTestNative_cachedStyle,0,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    if (!AxsHomeBackdropGlassTestNativeFilterStructure(self.AxsHomeBackdropGlassTestNative_backdropLayer,self.AxsHomeBackdropGlassTestNative_cachedStyle==0 || self.backdropColorMatrixOverride.count==20,blur)) return NO;
    @try {
        id mesh=[self.AxsHomeBackdropGlassTestNative_backdropLayer valueForKey:@"meshTransform"];
        return AxsHomeBackdropGlassTestNativeAttachedMeshMatches(mesh,self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
    } @catch (NSException *exception) { (void)exception; return NO; }
}
- (void)axs_homeBackdropUpdateForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread]) return;
    self.layer.hidden=YES;
    CGSize size=self.bounds.size;
    if (!host || !isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !isfinite(host.layer.cornerRadius) || !isfinite(self.bounds.origin.x) || !isfinite(self.bounds.origin.y) ||
        (style!=0 && style!=1)) { _AxsHomeBackdropGlassTestNative_filtersConfigured=NO; return; }
    self.AxsHomeBackdropGlassTestNative_usesTabBarPreferences=NO; self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=NO;
    @try {
        if (!_AxsHomeBackdropGlassTestNative_filtersConfigured) [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:style];
        [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:style sourceView:nil];
        self.layer.hidden=![self axs_homeBackdropNativeReady];
    } @catch (NSException *exception) { (void)exception; _AxsHomeBackdropGlassTestNative_filtersConfigured=NO; self.layer.hidden=YES; }
}

// Used only by explicit non-Dock route owners after an update readback failed.
// Cached geometry can still match after UIKit/CA has reset the live filter/mesh.
// Reinstall once in the same transaction; never enqueue retries or relax readiness.
- (BOOL)axs_homeBackdropRebuildForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread] || !host || (style!=0 && style!=1)) return NO;
    _AxsHomeBackdropGlassTestNative_filtersConfigured=NO;
    self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero;
    self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=NO;
    [self axs_homeBackdropUpdateForHost:host style:style];
    return [self axs_homeBackdropNativeReady];
}

- (BOOL)axs_homeBackdropUseOriginalSearchLifecycle {
    return AxsHomeBackdropGlassTestNativeUsesOriginalSearchLifecycle(self);
}
- (void)axs_homeBackdropUpdateOriginalSearchForHost:(UIView *)host style:(NSInteger)style {
    if (!AxsHomeBackdropGlassTestNativeUsesOriginalSearchLifecycle(self)) return;
    [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:style sourceView:nil];
}
- (BOOL)axs_homeBackdropUseOriginalWidgetLifecycle {
    return AxsHomeBackdropGlassTestNativeUsesOriginalWidgetLifecycle(self);
}
- (BOOL)axs_homeBackdropUpdateOriginalWidgetForHost:(UIView *)host style:(NSInteger)style {
    if (!AxsHomeBackdropGlassTestNativeUsesOriginalWidgetLifecycle(self) ||
        !NSThread.isMainThread || !host || (style!=0 && style!=1)) return NO;
    BOOL wasVisible=(self.superview!=nil && !self.layer.hidden);
    @try {
        if (!_AxsHomeBackdropGlassTestNative_filtersConfigured)
            [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:style];
        [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:style sourceView:nil];
        BOOL ready=[self axs_homeBackdropNativeReady];
        if (ready || wasVisible) self.layer.hidden=NO;
        return ready;
    } @catch (NSException *exception) {
        (void)exception;
        if (wasVisible) self.layer.hidden=NO;
        return NO;
    }
}

// ARC emits original .cxx_destruct (0x19658) for the 31 strong ivars, in reverse declaration order.
@end
