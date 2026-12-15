#import "AxsHomeBackdropGlassTestVolume.h"
#import "AxsHomeBackdropGlassTestAdditionsConfig.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#include <math.h>
#include <float.h>
#include <string.h>

/*
 * Isolated Volume HUD integration with typed host hooks and native-renderer
 * injection. Feature gate and renderer readiness fail closed; see VOLUME.md for
 * explicitly partial animation equivalence. No original authorization is used.
 */
static const void *AxsHomeBackdropGlassTestVolumeGlassKey=&AxsHomeBackdropGlassTestVolumeGlassKey;
static const void *AxsHomeBackdropGlassTestVolumeReconcilingKey=&AxsHomeBackdropGlassTestVolumeReconcilingKey;
static const void *AxsHomeBackdropGlassTestVolumeObserverKey=&AxsHomeBackdropGlassTestVolumeObserverKey;
static const void *AxsHomeBackdropGlassTestVolumeRadiusKey=&AxsHomeBackdropGlassTestVolumeRadiusKey;
static const void *AxsHomeBackdropGlassTestVolumeAnimationSourcesKey=&AxsHomeBackdropGlassTestVolumeAnimationSourcesKey;
static NSString * const AxsHomeBackdropGlassTestVolumeAnimationPrefix=@"AxsHomeBackdropGlassTestVolume.animation.";

static CGFloat AxsHomeBackdropGlassTestVolumeCapsuleRadius(CGSize size) {
    if (!isfinite(size.width) || !isfinite(size.height) || size.width<=0.0 || size.height<=0.0) return 0.0;
    return 0.5*fmin(size.width,size.height);
}
static NSValue *AxsHomeBackdropGlassTestVolumeSizeValue(id value) {
    if (![value isKindOfClass:NSValue.class]) return nil;
    const char *type=[value objCType];
    if (type && (strcmp(type,@encode(CGRect))==0 || strcmp(type,@encode(CGSize))==0)) return value;
    return nil;
}
static NSNumber *AxsHomeBackdropGlassTestVolumeRadiusValue(id value, CGFloat fallback, BOOL sizeIsCapsule) {
    NSValue *boxed=AxsHomeBackdropGlassTestVolumeSizeValue(value);
    if (boxed) {
        const char *type=boxed.objCType;
        if (strcmp(type,@encode(CGRect))==0) { CGRect r=boxed.CGRectValue; return @(AxsHomeBackdropGlassTestVolumeCapsuleRadius(r.size)); }
        CGSize size=boxed.CGSizeValue;
        return @(sizeIsCapsule ? AxsHomeBackdropGlassTestVolumeCapsuleRadius(size) : fallback);
    }
    if ([value isKindOfClass:NSNumber.class]) { double v=[value doubleValue]; return isfinite(v) ? @(fmax(0.0,v)) : @(fallback); }
    return @(fallback);
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeRadiusAnimation(CAAnimation *source, CGFloat fallback, CALayer *fromLayer, CALayer *toLayer) {
    if (!source) return nil;
    if ([source isKindOfClass:CAAnimationGroup.class]) {
        CAAnimationGroup *group=(CAAnimationGroup *)[source copy];
        NSMutableArray *converted=[NSMutableArray array];
        for (CAAnimation *child in ((CAAnimationGroup *)source).animations) {
            CAAnimation *next=AxsHomeBackdropGlassTestVolumeRadiusAnimation(child,fallback,fromLayer,toLayer);
            if (next) [converted addObject:next];
        }
        if (!converted.count) return nil;
        group.animations=converted;
        return group;
    }
    if (![source isKindOfClass:CAPropertyAnimation.class]) return nil;
    CAPropertyAnimation *property=(CAPropertyAnimation *)source;
    NSString *keyPath=property.keyPath;
    BOOL corner=[keyPath isEqualToString:@"cornerRadius"];
    BOOL bounds=[keyPath isEqualToString:@"bounds"] || [keyPath isEqualToString:@"bounds.size"];
    if (!corner && !bounds) return nil;
    CAPropertyAnimation *copy=(CAPropertyAnimation *)[source copy];
    copy.keyPath=@"cornerRadius";
    if ([source isKindOfClass:CAKeyframeAnimation.class]) {
        CAKeyframeAnimation *key=(CAKeyframeAnimation *)source;
        if (key.values.count) {
            NSMutableArray *values=[NSMutableArray arrayWithCapacity:key.values.count];
            for (id value in key.values) [values addObject:AxsHomeBackdropGlassTestVolumeRadiusValue(value,fallback,bounds)];
            ((CAKeyframeAnimation *)copy).values=values;
        } else if (key.path) return nil;
        return copy;
    }
    if (![source isKindOfClass:CABasicAnimation.class]) return nil;
    CABasicAnimation *basic=(CABasicAnimation *)source;
    CABasicAnimation *converted=(CABasicAnimation *)copy;
    CGFloat presentationRadius=fromLayer.presentationLayer ? ((CALayer *)fromLayer.presentationLayer).cornerRadius : fallback;
    id from=basic.fromValue ?: @(presentationRadius);
    id to=basic.toValue ?: @(fallback);
    if (basic.fromValue) converted.fromValue=AxsHomeBackdropGlassTestVolumeRadiusValue(from,fallback,bounds);
    else converted.fromValue=@(presentationRadius);
    if (basic.toValue) converted.toValue=AxsHomeBackdropGlassTestVolumeRadiusValue(to,fallback,bounds);
    else converted.toValue=@(fallback);
    if (basic.byValue) {
        NSNumber *by=AxsHomeBackdropGlassTestVolumeRadiusValue(basic.byValue,0.0,bounds);
        converted.byValue=by;
    }
    (void)toLayer;
    return converted;
}
static NSString *AxsHomeBackdropGlassTestVolumeGeometryKeyPath(CAAnimation *animation) {
    if (![animation isKindOfClass:CAPropertyAnimation.class]) return nil;
    NSString *keyPath=((CAPropertyAnimation *)animation).keyPath;
    NSSet *supported=[NSSet setWithArray:@[@"bounds",@"bounds.size",@"position",@"position.x",@"position.y"]];
    return [supported containsObject:keyPath] ? keyPath : nil;
}
static id AxsHomeBackdropGlassTestVolumeMapGeometryValue(id value, NSString *keyPath, CGRect from, CGRect to, BOOL delta) {
    if (![value isKindOfClass:NSValue.class]) return value;
    const char *type=[value objCType];
    CGFloat sx=fabs(from.size.width)>DBL_EPSILON ? to.size.width/from.size.width : 1.0;
    CGFloat sy=fabs(from.size.height)>DBL_EPSILON ? to.size.height/from.size.height : 1.0;
    CGFloat dx=delta ? 0.0 : to.origin.x-from.origin.x*sx;
    CGFloat dy=delta ? 0.0 : to.origin.y-from.origin.y*sy;
    if (type && strcmp(type,@encode(CGRect))==0) {
        CGRect r=[value CGRectValue]; r.origin=CGPointMake(r.origin.x*sx+dx,r.origin.y*sy+dy);
        r.size=CGSizeMake(r.size.width*sx,r.size.height*sy); return [NSValue valueWithCGRect:r];
    }
    if (type && strcmp(type,@encode(CGSize))==0) {
        CGSize s=[value CGSizeValue]; return [NSValue valueWithCGSize:CGSizeMake(s.width*sx,s.height*sy)];
    }
    if (type && strcmp(type,@encode(CGPoint))==0) {
        CGPoint p=[value CGPointValue]; return [NSValue valueWithCGPoint:CGPointMake(p.x*sx+dx,p.y*sy+dy)];
    }
    if ([value respondsToSelector:@selector(doubleValue)]) {
        double x=[value doubleValue];
        if ([keyPath isEqualToString:@"position.x"]) return @(x*sx+(delta?0.0:dx));
        if ([keyPath isEqualToString:@"position.y"]) return @(x*sy+(delta?0.0:dy));
    }
    return value;
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeGeometryAnimation(CAAnimation *source, CGRect from, CGRect to) {
    if (!source) return nil;
    if ([source isKindOfClass:CAAnimationGroup.class]) {
        CAAnimationGroup *group=(CAAnimationGroup *)[source copy]; NSMutableArray *animations=[NSMutableArray array];
        for (CAAnimation *child in ((CAAnimationGroup *)source).animations) {
            CAAnimation *copy=AxsHomeBackdropGlassTestVolumeGeometryAnimation(child,from,to); if (copy) [animations addObject:copy];
        }
        if (!animations.count) return nil; group.animations=animations; return group;
    }
    NSString *keyPath=AxsHomeBackdropGlassTestVolumeGeometryKeyPath(source); if (!keyPath) return nil;
    if (![source isKindOfClass:CAPropertyAnimation.class]) return nil;
    if ([source isKindOfClass:CAKeyframeAnimation.class]) {
        CAKeyframeAnimation *key=(CAKeyframeAnimation *)source;
        if (!key.values.count && !key.path) return nil;
        CAKeyframeAnimation *copy=(CAKeyframeAnimation *)[source copy];
        if (key.values.count) {
            NSMutableArray *values=[NSMutableArray arrayWithCapacity:key.values.count];
            for (id value in key.values) [values addObject:AxsHomeBackdropGlassTestVolumeMapGeometryValue(value,keyPath,from,to,NO) ?: NSNull.null];
            copy.values=values;
        }
        if (key.path) {
            CGAffineTransform t=CGAffineTransformMake(to.size.width/fmax(fabs(from.size.width),DBL_EPSILON),0,0,
                to.size.height/fmax(fabs(from.size.height),DBL_EPSILON),to.origin.x-from.origin.x,to.origin.y-from.origin.y);
            CGPathRef path=CGPathCreateCopyByTransformingPath(key.path,&t); if (path) { copy.path=path; CGPathRelease(path); }
        }
        return copy;
    }
    if (![source isKindOfClass:CABasicAnimation.class]) return nil;
    CABasicAnimation *basic=(CABasicAnimation *)source,*copy=(CABasicAnimation *)[source copy];
    if (basic.fromValue) copy.fromValue=AxsHomeBackdropGlassTestVolumeMapGeometryValue(basic.fromValue,keyPath,from,to,NO);
    if (basic.toValue) copy.toValue=AxsHomeBackdropGlassTestVolumeMapGeometryValue(basic.toValue,keyPath,from,to,NO);
    if (basic.byValue) copy.byValue=AxsHomeBackdropGlassTestVolumeMapGeometryValue(basic.byValue,keyPath,from,to,YES);
    return copy;
}
static void AxsHomeBackdropGlassTestVolumeInstallAnimation(CAAnimation *animation, CALayer *from, CALayer *to, NSString *key) {
    CAAnimation *copy=[animation copy]; if (copy.beginTime!=0.0) copy.beginTime=[to convertTime:copy.beginTime fromLayer:from];
    copy.delegate=nil; [to addAnimation:copy forKey:key];
}
static void AxsHomeBackdropGlassTestVolumeSyncGeometry(CALayer *from, CALayer *to, NSString *namespace) {
    if (!from || !to) return;
    NSMutableDictionary<NSString *,CAAnimation *> *tokens=objc_getAssociatedObject(to,AxsHomeBackdropGlassTestVolumeAnimationSourcesKey);
    if (![tokens isKindOfClass:NSMutableDictionary.class]) tokens=[NSMutableDictionary dictionary];
    NSMutableSet<NSString *> *wanted=[NSMutableSet set]; CGRect fromBounds=from.bounds,toBounds=to.bounds;
    for (NSString *sourceKey in from.animationKeys ?: @[]) {
        CAAnimation *source=[from animationForKey:sourceKey];
        CAAnimation *converted=AxsHomeBackdropGlassTestVolumeGeometryAnimation(source,fromBounds,toBounds); if (!converted) continue;
        NSString *targetKey=[namespace stringByAppendingFormat:@".%@",sourceKey]; [wanted addObject:targetKey];
        if (tokens[sourceKey]==source && [to animationForKey:targetKey]) continue;
        AxsHomeBackdropGlassTestVolumeInstallAnimation(converted,from,to,targetKey); tokens[sourceKey]=source;
    }
    for (NSString *key in to.animationKeys ?: @[]) if ([key hasPrefix:[namespace stringByAppendingString:@"."]] && ![wanted containsObject:key]) {
        [to removeAnimationForKey:key]; [tokens removeObjectForKey:[key substringFromIndex:namespace.length+1]];
    }
    objc_setAssociatedObject(to,AxsHomeBackdropGlassTestVolumeAnimationSourcesKey,tokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static CABasicAnimation *AxsHomeBackdropGlassTestVolumeNativeCornerCompensation(CABasicAnimation *source) {
    if (![source.keyPath isEqualToString:@"cornerRadius"] || !source.isAdditive) return nil;
    CABasicAnimation *compensation=(CABasicAnimation *)[source copy];
    compensation.additive=NO;
    if ([source.fromValue respondsToSelector:@selector(doubleValue)]) compensation.fromValue=@(-[source.fromValue doubleValue]);
    if ([source.toValue respondsToSelector:@selector(doubleValue)]) compensation.toValue=@(-[source.toValue doubleValue]);
    if ([source.byValue respondsToSelector:@selector(doubleValue)]) compensation.byValue=@(-[source.byValue doubleValue]);
    compensation.delegate=nil;
    return compensation;
}
static void AxsHomeBackdropGlassTestVolumeSyncAnimations(UIView *root, UIView *sourceView, UIView *glass, CGFloat radius) {
    CALayer *geometryFrom=(sourceView ?: root).layer, *to=glass.layer;
    CALayer *from=geometryFrom;
    NSMutableDictionary<NSString *,CAAnimation *> *tokens=objc_getAssociatedObject(root,AxsHomeBackdropGlassTestVolumeAnimationSourcesKey);
    if (![tokens isKindOfClass:NSMutableDictionary.class]) tokens=[NSMutableDictionary dictionary];
    NSMutableSet<NSString *> *wanted=[NSMutableSet set];
    for (NSString *sourceKey in from.animationKeys ?: @[]) {
        CAAnimation *source=[from animationForKey:sourceKey];
        CAAnimation *copy=AxsHomeBackdropGlassTestVolumeRadiusAnimation(source,radius,from,to);
        if (!copy) continue;
        NSString *targetKey=[AxsHomeBackdropGlassTestVolumeAnimationPrefix stringByAppendingString:sourceKey];
        CABasicAnimation *compensation=[source isKindOfClass:CABasicAnimation.class] ? AxsHomeBackdropGlassTestVolumeNativeCornerCompensation((CABasicAnimation *)source) : nil;
        NSString *compensationKey=[AxsHomeBackdropGlassTestVolumeAnimationPrefix stringByAppendingFormat:@"nativeCompensation.%@",sourceKey];
        [wanted addObject:targetKey]; if (compensation) [wanted addObject:compensationKey];
        BOOL mainReady=tokens[sourceKey]==source && [to animationForKey:targetKey]!=nil;
        BOOL compensationReady=!compensation || [to animationForKey:compensationKey]!=nil;
        if (mainReady && compensationReady) continue;
        AxsHomeBackdropGlassTestVolumeInstallAnimation(copy,from,to,targetKey);
        tokens[sourceKey]=source;
        if (compensation) AxsHomeBackdropGlassTestVolumeInstallAnimation(compensation,from,to,compensationKey);
    }
    for (NSString *key in to.animationKeys ?: @[]) if ([key hasPrefix:AxsHomeBackdropGlassTestVolumeAnimationPrefix] && ![wanted containsObject:key]) {
        [to removeAnimationForKey:key];
        [tokens removeObjectForKey:[key substringFromIndex:AxsHomeBackdropGlassTestVolumeAnimationPrefix.length]];
    }
    id<AxsHomeBackdropGlassTestVolumeRenderer> renderer=(id<AxsHomeBackdropGlassTestVolumeRenderer>)glass;
    if ([glass respondsToSelector:@selector(AxsHomeBackdropGlassTestVolumeContentView)])
        AxsHomeBackdropGlassTestVolumeSyncGeometry(geometryFrom,renderer.AxsHomeBackdropGlassTestVolumeContentView.layer,@"AxsHomeBackdropGlassTestVolume.geometry.content");
    if ([glass respondsToSelector:@selector(AxsHomeBackdropGlassTestVolumeBackdropLayer)])
        AxsHomeBackdropGlassTestVolumeSyncGeometry(geometryFrom,renderer.AxsHomeBackdropGlassTestVolumeBackdropLayer,@"AxsHomeBackdropGlassTestVolume.geometry.backdrop");
    if ([glass respondsToSelector:@selector(AxsHomeBackdropGlassTestVolumeForegroundView)])
        AxsHomeBackdropGlassTestVolumeSyncGeometry(geometryFrom,renderer.AxsHomeBackdropGlassTestVolumeForegroundView.layer,@"AxsHomeBackdropGlassTestVolume.geometry.foreground");
    objc_setAssociatedObject(root,AxsHomeBackdropGlassTestVolumeAnimationSourcesKey,tokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}


typedef struct {
    __unsafe_unretained Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
} AxsHomeBackdropGlassTestVolumeHook;

static AxsHomeBackdropGlassTestVolumeHook AxsHomeBackdropGlassTestVolumeHooks[24];
static NSUInteger AxsHomeBackdropGlassTestVolumeHookCount;
static BOOL AxsHomeBackdropGlassTestVolumeInstallAttempted;
static BOOL AxsHomeBackdropGlassTestVolumeInstallComplete;
static BOOL AxsHomeBackdropGlassTestVolumeObserverInstalled;
static NSUInteger AxsHomeBackdropGlassTestVolumeHookFailures;
static NSUInteger AxsHomeBackdropGlassTestVolumeRendererFailures;
static NSUInteger AxsHomeBackdropGlassTestVolumeLayoutSyncCount;
static Class AxsHomeBackdropGlassTestVolumeInjectedRendererClass;
static AxsHomeBackdropGlassTestVolumeSourceViewProvider AxsHomeBackdropGlassTestVolumeSourceProvider;

void AxsHomeBackdropGlassTestVolumeSetRendererClass(Class rendererClass) {
    NSCAssert(NSThread.isMainThread,@"Set Volume renderer on main thread");
    AxsHomeBackdropGlassTestVolumeInjectedRendererClass=rendererClass;
    AxsHomeBackdropGlassTestVolumeRefreshAll();
}
void AxsHomeBackdropGlassTestVolumeSetSourceViewProvider(AxsHomeBackdropGlassTestVolumeSourceViewProvider provider) {
    NSCAssert(NSThread.isMainThread,@"Set Volume source provider on main thread");
    AxsHomeBackdropGlassTestVolumeSourceProvider=[provider copy];
    AxsHomeBackdropGlassTestVolumeRefreshAll();
}

static void AxsHomeBackdropGlassTestVolumeReconcile(UIView *view);
static UIView *AxsHomeBackdropGlassTestVolumeRootForView(UIView *view);
static void AxsHomeBackdropGlassTestVolumeRefreshTree(UIView *view);

typedef struct { AxsHomeBackdropGlassTestVolumeHook *slot; __unsafe_unretained id object; SEL selector; } AxsHomeBackdropGlassTestVolumeActiveCall;
static __thread AxsHomeBackdropGlassTestVolumeActiveCall AxsHomeBackdropGlassTestVolumeActive;
static AxsHomeBackdropGlassTestVolumeHook *AxsHomeBackdropGlassTestVolumeFindHook(id object, SEL selector) {
    for (Class cls=object ? object_getClass(object) : Nil; cls; cls=class_getSuperclass(cls)) {
        for (NSUInteger i=0;i<AxsHomeBackdropGlassTestVolumeHookCount;i++) {
            AxsHomeBackdropGlassTestVolumeHook *slot=&AxsHomeBackdropGlassTestVolumeHooks[i];
            if (!(slot==AxsHomeBackdropGlassTestVolumeActive.slot && object==AxsHomeBackdropGlassTestVolumeActive.object && selector==AxsHomeBackdropGlassTestVolumeActive.selector) && slot->owner==cls && slot->selector==selector) return slot;
        }
    }
    return NULL;
}
static void AxsHomeBackdropGlassTestVolumeAfterCall(id object, SEL selector, id argument) {
    UIView *affected=[object isKindOfClass:UIView.class] ? object : nil;
    if (selector==@selector(didAddSubview:) && [argument isKindOfClass:UIView.class]) affected=argument;
    if (![NSThread isMainThread]) {
        __weak UIView *weakAffected=affected;
        dispatch_async(dispatch_get_main_queue(), ^{ UIView *strong=weakAffected; if (strong) AxsHomeBackdropGlassTestVolumeReconcile(strong); });
        return;
    }
    if (affected) AxsHomeBackdropGlassTestVolumeReconcile(affected);
}
#define AXS_VOLUME_INVOKE_BEGIN() AxsHomeBackdropGlassTestVolumeHook *h=AxsHomeBackdropGlassTestVolumeFindHook(self,cmd); AxsHomeBackdropGlassTestVolumeActiveCall previous=AxsHomeBackdropGlassTestVolumeActive; AxsHomeBackdropGlassTestVolumeActive=(AxsHomeBackdropGlassTestVolumeActiveCall){h,self,cmd}
#define AXS_VOLUME_INVOKE_END(arg) AxsHomeBackdropGlassTestVolumeActive=previous; AxsHomeBackdropGlassTestVolumeAfterCall(self,cmd,(arg))
static void AxsHomeBackdropGlassTestVolumeHookVoid(id self, SEL cmd) {
    AXS_VOLUME_INVOKE_BEGIN(); if (h && h->original) ((void(*)(id,SEL))h->original)(self,cmd); AXS_VOLUME_INVOKE_END(nil);
}
static void AxsHomeBackdropGlassTestVolumeHookObject(id self, SEL cmd, id value) {
    AXS_VOLUME_INVOKE_BEGIN(); if (h && h->original) ((void(*)(id,SEL,id))h->original)(self,cmd,value); AXS_VOLUME_INVOKE_END(value);
}
static void AxsHomeBackdropGlassTestVolumeHookBool(id self, SEL cmd, BOOL value) {
    AXS_VOLUME_INVOKE_BEGIN(); if (h && h->original) ((void(*)(id,SEL,BOOL))h->original)(self,cmd,value); AXS_VOLUME_INVOKE_END(nil);
}
static void AxsHomeBackdropGlassTestVolumeHookCGRect(id self, SEL cmd, CGRect value) {
    AXS_VOLUME_INVOKE_BEGIN(); if (h && h->original) ((void(*)(id,SEL,CGRect))h->original)(self,cmd,value); AXS_VOLUME_INVOKE_END(nil);
}
static void AxsHomeBackdropGlassTestVolumeHookCGPoint(id self, SEL cmd, CGPoint value) {
    AXS_VOLUME_INVOKE_BEGIN(); if (h && h->original) ((void(*)(id,SEL,CGPoint))h->original)(self,cmd,value); AXS_VOLUME_INVOKE_END(nil);
}
static void AxsHomeBackdropGlassTestVolumeHookCGFloat(id self, SEL cmd, CGFloat value) {
    AXS_VOLUME_INVOKE_BEGIN(); if (h && h->original) ((void(*)(id,SEL,CGFloat))h->original)(self,cmd,value);
    if (cmd==@selector(setContinuousSliderCornerRadius:) && isfinite(value)) {
        UIView *root=AxsHomeBackdropGlassTestVolumeRootForView([self isKindOfClass:UIView.class] ? self : nil);
        if (root) objc_setAssociatedObject(root,AxsHomeBackdropGlassTestVolumeRadiusKey,@(fmax(0.0,value)),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    AXS_VOLUME_INVOKE_END(nil);
}
#undef AXS_VOLUME_INVOKE_BEGIN
#undef AXS_VOLUME_INVOKE_END


static BOOL AxsHomeBackdropGlassTestVolumeInstallOne(Class cls, const char *name, IMP replacement) {
    if (!cls || !name || !replacement || AxsHomeBackdropGlassTestVolumeHookCount>=24) return NO;
    SEL selector=sel_registerName(name);
    Method method=class_getInstanceMethod(cls,selector);
    if (!method) return NO;
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestVolumeHookCount;i++)
        if (AxsHomeBackdropGlassTestVolumeHooks[i].owner==cls && AxsHomeBackdropGlassTestVolumeHooks[i].selector==selector) return YES;
    const char *types=method_getTypeEncoding(method);
    IMP prior=method_getImplementation(method);
    AxsHomeBackdropGlassTestVolumeHook *slot=&AxsHomeBackdropGlassTestVolumeHooks[AxsHomeBackdropGlassTestVolumeHookCount++];
    slot->owner=cls; slot->selector=selector; slot->original=prior; slot->replacement=replacement;
    if (class_addMethod(cls,selector,replacement,types)) return YES; // safely override inherited method
    IMP replaced=class_replaceMethod(cls,selector,replacement,types); // method was owned by cls
    if (replaced) { slot->original=replaced; return YES; }
    AxsHomeBackdropGlassTestVolumeHookCount--; return NO;
}
static Class AxsHomeBackdropGlassTestVolumeClass(NSString *name) { return NSClassFromString(name); }

static void AxsHomeBackdropGlassTestVolumeInstallObserver(void) {
    if (AxsHomeBackdropGlassTestVolumeObserverInstalled) return;
    AxsHomeBackdropGlassTestVolumeObserverInstalled=YES;
    id token=[[NSNotificationCenter defaultCenter] addObserverForName:AxsHomeBackdropGlassTestAdditionsPreferencesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n) {
        AxsHomeBackdropGlassTestVolumeRefreshAll();
    }];
    objc_setAssociatedObject(NSProcessInfo.processInfo, AxsHomeBackdropGlassTestVolumeObserverKey, token, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void AxsHomeBackdropGlassTestVolumeInstallHooks(void) {
    NSCAssert(NSThread.isMainThread,@"Volume hooks must be installed on main thread");
    if (AxsHomeBackdropGlassTestVolumeInstallAttempted && AxsHomeBackdropGlassTestVolumeInstallComplete) return;
    AxsHomeBackdropGlassTestVolumeInstallAttempted=YES;
    AxsHomeBackdropGlassTestAdditionsStartPreferences();
    AxsHomeBackdropGlassTestVolumeInstallObserver();
    Class material=AxsHomeBackdropGlassTestVolumeClass(@"MTMaterialView");
    Class wrapper=AxsHomeBackdropGlassTestVolumeClass(@"SBElasticSliderMaterialWrapperView");
    Class slider=AxsHomeBackdropGlassTestVolumeClass(@"SBElasticSliderView");
    Class volume=AxsHomeBackdropGlassTestVolumeClass(@"SBElasticVolumeSliderView");
    Class base=AxsHomeBackdropGlassTestVolumeClass(@"_CCUIBaseSliderContentView");
    BOOL ok=YES;
#define AXS_V_HOOK(c,s,f) do { if ((c) && !AxsHomeBackdropGlassTestVolumeInstallOne((c),(s),(IMP)(f))) { ok=NO; AxsHomeBackdropGlassTestVolumeHookFailures++; } } while(0)
    AXS_V_HOOK(material,"didMoveToWindow",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(material,"layoutSubviews",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(material,"setHidden:",AxsHomeBackdropGlassTestVolumeHookBool);
    AXS_V_HOOK(material,"setFrame:",AxsHomeBackdropGlassTestVolumeHookCGRect);
    AXS_V_HOOK(material,"setBounds:",AxsHomeBackdropGlassTestVolumeHookCGRect);
    AXS_V_HOOK(material,"setCenter:",AxsHomeBackdropGlassTestVolumeHookCGPoint);
    AXS_V_HOOK(wrapper,"_setContinuousCornerRadius:",AxsHomeBackdropGlassTestVolumeHookCGFloat);
    AXS_V_HOOK(wrapper,"setContinuousCornerRadius:",AxsHomeBackdropGlassTestVolumeHookCGFloat);
    AXS_V_HOOK(wrapper,"didMoveToWindow",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(wrapper,"didAddSubview:",AxsHomeBackdropGlassTestVolumeHookObject);
    AXS_V_HOOK(wrapper,"layoutSubviews",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(wrapper,"layoutSublayersOfLayer:",AxsHomeBackdropGlassTestVolumeHookObject);
    AXS_V_HOOK(slider,"setContinuousSliderCornerRadius:",AxsHomeBackdropGlassTestVolumeHookCGFloat);
    AXS_V_HOOK(slider,"didMoveToWindow",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(slider,"layoutSubviews",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(slider,"layoutSublayersOfLayer:",AxsHomeBackdropGlassTestVolumeHookObject);
    AXS_V_HOOK(volume,"setContinuousSliderCornerRadius:",AxsHomeBackdropGlassTestVolumeHookCGFloat);
    AXS_V_HOOK(volume,"didMoveToWindow",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(volume,"layoutSubviews",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(volume,"layoutSublayersOfLayer:",AxsHomeBackdropGlassTestVolumeHookObject);
    AXS_V_HOOK(base,"didMoveToWindow",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(base,"didAddSubview:",AxsHomeBackdropGlassTestVolumeHookObject);
    AXS_V_HOOK(base,"layoutSubviews",AxsHomeBackdropGlassTestVolumeHookVoid);
    AXS_V_HOOK(base,"layoutSublayersOfLayer:",AxsHomeBackdropGlassTestVolumeHookObject);
#undef AXS_V_HOOK
    AxsHomeBackdropGlassTestVolumeInstallComplete=ok && AxsHomeBackdropGlassTestVolumeHookCount==24;
    AxsHomeBackdropGlassTestVolumeRefreshAll();
}

static UIView *AxsHomeBackdropGlassTestVolumeRootForView(UIView *view) {
    Class rootClass=AxsHomeBackdropGlassTestVolumeClass(@"SBElasticVolumeSliderView");
    for (UIView *candidate=view; candidate; candidate=candidate.superview)
        if (rootClass && [candidate isKindOfClass:rootClass]) return candidate;
    return nil;
}
static void AxsHomeBackdropGlassTestVolumeRemove(UIView *root) {
    UIView *glass=objc_getAssociatedObject(root,AxsHomeBackdropGlassTestVolumeGlassKey);
    if (glass) { [glass removeFromSuperview]; objc_setAssociatedObject(root,AxsHomeBackdropGlassTestVolumeGlassKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
static void AxsHomeBackdropGlassTestVolumeReconcile(UIView *view) {
    if (![NSThread isMainThread] || ![view isKindOfClass:UIView.class]) return;
    UIView *root=AxsHomeBackdropGlassTestVolumeRootForView(view);
    if (!root) return;
    if ([objc_getAssociatedObject(root,AxsHomeBackdropGlassTestVolumeReconcilingKey) boolValue]) return;
    objc_setAssociatedObject(root,AxsHomeBackdropGlassTestVolumeReconcilingKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        BOOL enabled=AxsHomeBackdropGlassTestAdditionsFeatureEnabled(@"LiquidifyVolumeHUDEnabled");
        CGRect bounds=root.bounds;
        NSNumber *configuredRadius=objc_getAssociatedObject(root,AxsHomeBackdropGlassTestVolumeRadiusKey);
        CGFloat requestedRadius=configuredRadius ? configuredRadius.doubleValue : root.layer.cornerRadius;
        if (!enabled || !root.window || CGRectGetWidth(bounds)<=1.0 || CGRectGetHeight(bounds)<=1.0 || !isfinite(requestedRadius)) {
            AxsHomeBackdropGlassTestVolumeRemove(root); return;
        }
        UIView *glass=objc_getAssociatedObject(root,AxsHomeBackdropGlassTestVolumeGlassKey);
        Class expectedClass=AxsHomeBackdropGlassTestVolumeInjectedRendererClass ?: AxsHomeBackdropGlassTestNativeView.class;
        if (glass && ![glass isKindOfClass:expectedClass]) { AxsHomeBackdropGlassTestVolumeRemove(root); glass=nil; }
        if (!glass) {
            if (AxsHomeBackdropGlassTestVolumeInjectedRendererClass) {
                id<AxsHomeBackdropGlassTestVolumeRenderer> renderer=(id<AxsHomeBackdropGlassTestVolumeRenderer>)AxsHomeBackdropGlassTestVolumeInjectedRendererClass;
                glass=(UIView *)[renderer AxsHomeBackdropGlassTestVolumeCreateWithFrame:bounds];
            } else {
                glass=[AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:bounds];
            }
            if (![glass isKindOfClass:UIView.class]) { AxsHomeBackdropGlassTestVolumeRendererFailures++; return; }
            glass.userInteractionEnabled=NO;
            glass.accessibilityElementsHidden=YES;
            glass.isAccessibilityElement=NO;
            glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
            [root addSubview:glass];
            objc_setAssociatedObject(root,AxsHomeBackdropGlassTestVolumeGlassKey,glass,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        glass.frame=bounds;
        CGFloat diameter=fmin(CGRectGetWidth(bounds),CGRectGetHeight(bounds));
        CGFloat radius=fmin(fmax(requestedRadius,0.0),diameter*0.5);
        glass.layer.cornerRadius=radius;
        glass.layer.maskedCorners=root.layer.maskedCorners;
        glass.layer.cornerCurve=root.layer.cornerCurve ?: kCACornerCurveCircular;
        UIView *sourceView=AxsHomeBackdropGlassTestVolumeSourceProvider ? AxsHomeBackdropGlassTestVolumeSourceProvider(root) : nil;
        BOOL ready=NO;
        if (AxsHomeBackdropGlassTestVolumeInjectedRendererClass) {
            id<AxsHomeBackdropGlassTestVolumeRenderer> renderer=(id<AxsHomeBackdropGlassTestVolumeRenderer>)glass;
            NSMutableDictionary<NSString *,NSNumber *> *configuration=[NSMutableDictionary dictionary];
            NSDictionary<NSString *,NSString *> *mapping=@{@"LiquidifyGlassBlurRadius":@"blurRadius",
                @"LiquidifyGlassRefractionStrength":@"refractionStrength",
                @"LiquidifyGlassRefractionEdgeDistance":@"refractionEdgeDistance",
                @"LiquidifyGlassRefractionOuterEdgeDistance":@"refractionOuterEdgeDistance",
                @"LiquidifyGlassMeshCornerResolution":@"meshCornerResolution"};
            [mapping enumerateKeysAndObjectsUsingBlock:^(NSString *originalKey, NSString *rendererKey, __unused BOOL *stop) {
                id value=AxsHomeBackdropGlassTestAdditionsPreference(originalKey);
                if ([value isKindOfClass:NSNumber.class] && isfinite([value doubleValue])) configuration[rendererKey]=value;
            }];
            renderer.AxsHomeBackdropGlassTestVolumeConfigurationNumbers=configuration;
            renderer.AxsHomeBackdropGlassTestVolumeMeshEnabled=YES;
            [renderer AxsHomeBackdropGlassTestVolumeUpdateForHostView:root preferredStyle:0 sourceView:sourceView];
            ready=[renderer AxsHomeBackdropGlassTestVolumeNativeReady];
        } else {
            AxsHomeBackdropGlassTestNativeView *renderer=(AxsHomeBackdropGlassTestNativeView *)glass;
            [renderer axs_homeBackdropUpdateForHost:root style:0];
            ready=[renderer axs_homeBackdropNativeReady];
        }
        if (ready) AxsHomeBackdropGlassTestVolumeSyncAnimations(root,sourceView,glass,radius);
        glass.hidden=!ready;
        AxsHomeBackdropGlassTestVolumeLayoutSyncCount++;
    } @catch (__unused NSException *exception) {
        AxsHomeBackdropGlassTestVolumeRemove(root);
        AxsHomeBackdropGlassTestVolumeRendererFailures++;
    } @finally {
        objc_setAssociatedObject(root,AxsHomeBackdropGlassTestVolumeReconcilingKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
static void AxsHomeBackdropGlassTestVolumeRefreshTree(UIView *view) {
    if ([view isKindOfClass:AxsHomeBackdropGlassTestNativeView.class] ||
        (AxsHomeBackdropGlassTestVolumeInjectedRendererClass && [view isKindOfClass:AxsHomeBackdropGlassTestVolumeInjectedRendererClass])) return;
    if ([view isKindOfClass:AxsHomeBackdropGlassTestVolumeClass(@"SBElasticVolumeSliderView")]) AxsHomeBackdropGlassTestVolumeReconcile(view);
    for (UIView *child in view.subviews) AxsHomeBackdropGlassTestVolumeRefreshTree(child);
}
static NSArray<UIWindow *> *AxsHomeBackdropGlassTestVolumeWindows(void) {
    NSMutableArray<UIWindow *> *windows=[NSMutableArray array];
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
        if ([scene isKindOfClass:UIWindowScene.class]) [windows addObjectsFromArray:((UIWindowScene *)scene).windows];
    return windows;
}
void AxsHomeBackdropGlassTestVolumeRefreshAll(void) {
    if (![NSThread isMainThread]) { dispatch_async(dispatch_get_main_queue(), ^{ AxsHomeBackdropGlassTestVolumeRefreshAll(); }); return; }
    if (!AxsHomeBackdropGlassTestAdditionsFeatureEnabled(@"LiquidifyVolumeHUDEnabled")) {
        for (UIWindow *window in AxsHomeBackdropGlassTestVolumeWindows()) AxsHomeBackdropGlassTestVolumeRefreshTree(window);
        return;
    }
    for (UIWindow *window in AxsHomeBackdropGlassTestVolumeWindows()) AxsHomeBackdropGlassTestVolumeRefreshTree(window);
}

NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestVolumeImplementationStatus(void) {
    return @{@"phase":@"PARTIAL_IMPLEMENTATION_NOT_EQUIVALENT",
             @"hooksExpected":@24,
             @"hooksInstalled":@(AxsHomeBackdropGlassTestVolumeHookCount),
             @"hooksComplete":@(AxsHomeBackdropGlassTestVolumeInstallComplete),
             @"hookFailures":@(AxsHomeBackdropGlassTestVolumeHookFailures),
             @"rendererFailures":@(AxsHomeBackdropGlassTestVolumeRendererFailures),
             @"layoutSyncs":@(AxsHomeBackdropGlassTestVolumeLayoutSyncCount),
             @"rendererSourceViewPublicAPI":@YES,
             @"rendererSourceProviderInjected":@(AxsHomeBackdropGlassTestVolumeSourceProvider!=nil),
             @"rendererInternalContentLayerPublicAPI":@YES,
             @"rootLayerRadiusAnimation":@YES,
             @"rootLayerBoundsAnimation":@YES,
             @"recursiveGroupAndKeyframeTransform":@YES,
             @"nativeCornerCompensation":@YES,
             @"volumeAnimationEquivalence":@NO,
             @"partiallyPortedOriginalAddresses":@[@"0x236f8",@"0x23fd4",@"0x246c0",@"0x24e24",@"0x25134",@"0x258e4"],
             @"unimplementedOriginalAddresses":@[@"0x1f224",@"0x21300",@"0x214cc",@"0x2178c",@"0x21980",@"0x21ef8",@"0x2210c",@"0x22220",@"0x22334",@"0x223dc",@"0x224a4",@"0x225a0",@"0x228a4",@"0x22994",@"0x22c38",@"0x22cc4",@"0x22e58",@"0x22efc",@"0x23138",@"0x23554",@"0x2365c",@"0x23d14",@"0x23de0",@"0x23e94"]};
}
