#import "AxsHomeBackdropGlassTestFolder.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import "AxsHomeBackdropGlassTestOriginalRoutes.h"
#import "AxsHomeBackdropGlassTestOverlay.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

/* Isolated SpringBoard-only 0x67f4-0x6974 / 0x8418 route adaptation.
 * Glass belongs to the exact folder root, NOT its descendant MTMaterialView.
 * Original 0x8028's two-second display-link corner driver is deliberately NOT
 * ported: prepare/cleanup reconcile once, plus one coalesced lifecycle recheck.
 * No App Library category pods, full-screen Home, global UIView hooks or timers.
 * The unrelated controller-background weighting preference is not implemented. */
static char AxsHomeBackdropGlassTestFolderStateKey;
static char AxsHomeBackdropGlassTestFolderChangeKey;
static BOOL AxsHomeBackdropGlassTestFolderBusy;
static BOOL AxsHomeBackdropGlassTestFolderDraining;
static BOOL AxsHomeBackdropGlassTestFolderQueued;
static NSUInteger AxsHomeBackdropGlassTestFolderInstallEvents;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestFolderRoots;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestFolderPending;

@interface AxsHomeBackdropGlassTestFolderChange : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic,weak) CALayer *layer;
@property(nonatomic) BOOL beforeHidden;
@property(nonatomic) BOOL beforeLayerHidden;
@property(nonatomic) BOOL installed;
@end
@implementation AxsHomeBackdropGlassTestFolderChange
@end
@interface AxsHomeBackdropGlassTestFolderState : NSObject
@property(nonatomic,weak) UIView *root;
@property(nonatomic,weak) UIWindow *window;
@property(nonatomic,strong) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestFolderChange *> *changes;
@property(nonatomic) BOOL pendingRestore;
@end
@implementation AxsHomeBackdropGlassTestFolderState
- (void)dealloc { [_glass.layer removeFromSuperlayer]; }
@end

static BOOL AxsHomeBackdropGlassTestFolderEnabled(void) {
    AxsHomeBackdropGlassTestSettings s=AxsHomeBackdropGlassTestCurrentSettings();
    return s.enabled && s.folderEnabled;
}
static BOOL AxsHomeBackdropGlassTestFolderOwn(id object) {
    return object && [NSStringFromClass(object_getClass(object))
        hasPrefix:@"AxsHomeBackdropGlassTest"];
}
static BOOL AxsHomeBackdropGlassTestFolderRoot(UIView *view) {
    return AxsHomeBackdropGlassTestOriginalIsKind(view,@"SBFolderIconImageView") ||
        AxsHomeBackdropGlassTestOriginalIsKind(view,@"SBFolderBackgroundView");
}
/* c198/c1f8: exclude self, next eight icon / six background ancestors. */
static UIView *AxsHomeBackdropGlassTestFolderAncestor(UIView *view) {
    UIView *cursor=view;
    for (NSUInteger i=0;i<6 && cursor;++i) {
        cursor=cursor.superview;
        if (AxsHomeBackdropGlassTestOriginalIsKind(cursor,@"SBFolderBackgroundView")) return cursor;
    }
    cursor=view;
    for (NSUInteger i=0;i<8 && cursor;++i) {
        cursor=cursor.superview;
        if (AxsHomeBackdropGlassTestOriginalIsKind(cursor,@"SBFolderIconImageView")) return cursor;
    }
    return nil;
}
static BOOL AxsHomeBackdropGlassTestFolderMaterial(UIView *view) {
    return AxsHomeBackdropGlassTestOriginalIsKind(view,@"MTMaterialView");
}
static void AxsHomeBackdropGlassTestFolderApply(UIView *root);
static void AxsHomeBackdropGlassTestFolderEvent(id object,NSUInteger event);

/* Safety adaptation of 0x8418's stop-at-material LIFO hide. Never hide a
 * material carrying foreground, another routed host, or unknown layer contents.
 * Budget exhaustion is unsafe, not permission to hide an unvisited subtree. */
static BOOL AxsHomeBackdropGlassTestFolderForeground(CALayer *layer,NSUInteger *budget) {
    if (!layer) return NO;
    if (!*budget) return YES;
    --*budget;
    id owner=layer.delegate;
    if (AxsHomeBackdropGlassTestFolderOwn(owner)) return NO;
    if ([owner isKindOfClass:UIView.class]) {
        UIView *view=owner;
        NSString *name=NSStringFromClass(object_getClass(view));
        if ([view isKindOfClass:UILabel.class] || [view isKindOfClass:UIImageView.class] ||
            [view isKindOfClass:UIControl.class] || [view isKindOfClass:UITextView.class] ||
            [name containsString:@"Glyph"] || [name containsString:@"Icon"] ||
            [name containsString:@"Hosting"] || AxsHomeBackdropGlassTestFolderRoot(view) ||
            AxsHomeBackdropGlassTestOriginalRouteForHost(view)!=AxsHomeBackdropGlassTestOriginalRouteNone)
            return YES;
    }
    if (layer.contents) return YES;
    for (CALayer *child in layer.sublayers.copy)
        if (AxsHomeBackdropGlassTestFolderForeground(child,budget)) return YES;
    return NO;
}
static UIView *AxsHomeBackdropGlassTestFolderFindMaterial(UIView *view,NSUInteger depth,
        NSUInteger *budget,BOOL *complete) {
    if (!view || !depth) return nil;
    for (UIView *child in view.subviews.copy) {
        if (!*budget) { *complete=NO; return nil; }
        --*budget;
        if (AxsHomeBackdropGlassTestFolderOwn(child)) continue;
        if (AxsHomeBackdropGlassTestFolderMaterial(child)) return child;
        UIView *match=AxsHomeBackdropGlassTestFolderFindMaterial(child,depth-1,budget,complete);
        if (match || !*complete) return match;
    }
    return nil;
}
static BOOL AxsHomeBackdropGlassTestFolderRestoreChange(AxsHomeBackdropGlassTestFolderChange *r) {
    UIView *view=r.view;
    if (!r.installed || !view) { r.installed=NO; return YES; }
    if (objc_getAssociatedObject(view,&AxsHomeBackdropGlassTestFolderChangeKey)!=r || view.layer!=r.layer) {
        r.installed=NO; return YES;
    }
    /* UIView.hidden and CALayer.hidden are paired: restoring one must not
     * clobber a layer-only native/third-party change to the other. */
    BOOL desiredView=view.hidden ? r.beforeHidden : view.hidden;
    BOOL desiredLayer=view.layer.hidden ? r.beforeLayerHidden : view.layer.hidden;
    @try {
        if (view.hidden!=desiredView) view.hidden=desiredView;
        if (view.layer!=r.layer) { r.installed=NO; return YES; }
        if (r.layer.hidden!=desiredLayer) r.layer.hidden=desiredLayer;
        if (view.hidden!=desiredView || r.layer.hidden!=desiredLayer) return NO;
        r.installed=NO;
        objc_setAssociatedObject(view,&AxsHomeBackdropGlassTestFolderChangeKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return YES;
    } @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestFolderRemove(UIView *root) {
    AxsHomeBackdropGlassTestFolderState *s=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestFolderStateKey);
    if (!s) return YES;
    [s.glass.layer removeFromSuperlayer];
    BOOL complete=YES;
    for (AxsHomeBackdropGlassTestFolderChange *r in s.changes.reverseObjectEnumerator)
        if (!AxsHomeBackdropGlassTestFolderRestoreChange(r)) complete=NO;
    s.pendingRestore=!complete;
    if (complete) {
        objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestFolderStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsHomeBackdropGlassTestFolderRoots removeObject:root];
    }
    return complete;
}

static BOOL AxsHomeBackdropGlassTestFolderSuppress(UIView *root,
        AxsHomeBackdropGlassTestFolderState *s,NSUInteger *budget) {
    NSMutableArray<UIView *> *materials=[NSMutableArray array];
    NSMutableArray<UIView *> *stack=[NSMutableArray arrayWithArray:root.subviews];
    while (stack.count) {
        if (!*budget) return NO;
        --*budget;
        UIView *v=stack.lastObject; [stack removeLastObject];
        if (AxsHomeBackdropGlassTestFolderOwn(v)) continue;
        if (AxsHomeBackdropGlassTestFolderMaterial(v)) [materials addObject:v];
        else [stack addObjectsFromArray:v.subviews.copy]; /* original stops at MTMaterialView */
    }
    NSMutableSet *live=[NSMutableSet setWithArray:materials];
    for (AxsHomeBackdropGlassTestFolderChange *r in s.changes.copy) {
        UIView *v=r.view;
        if (!v || ![live containsObject:v]) {
            if (!AxsHomeBackdropGlassTestFolderRestoreChange(r)) return NO;
            [s.changes removeObject:r];
        }
    }
    for (UIView *v in materials) {
        CALayer *layer=v.layer;
        AxsHomeBackdropGlassTestFolderChange *r=objc_getAssociatedObject(v,&AxsHomeBackdropGlassTestFolderChangeKey);
        NSUInteger layerBudget=512;
        if (AxsHomeBackdropGlassTestFolderForeground(layer,&layerBudget)) {
            if (r && r.installed) {
                if (!AxsHomeBackdropGlassTestFolderRestoreChange(r)) return NO;
                [s.changes removeObject:r];
            }
            continue;
        }
        if (r && r.installed && v.hidden && layer.hidden) continue;
        BOOL before=v.hidden, layerBefore=v.layer.hidden;
        if (!r) { r=[AxsHomeBackdropGlassTestFolderChange new]; r.view=v; r.layer=v.layer;
            r.beforeHidden=before; r.beforeLayerHidden=layerBefore; }
        @try { r.installed=YES; if (![s.changes containsObject:r]) [s.changes addObject:r]; objc_setAssociatedObject(v,&AxsHomeBackdropGlassTestFolderChangeKey,r,OBJC_ASSOCIATION_RETAIN_NONATOMIC); v.hidden=YES; if (v.layer!=r.layer) return NO; r.layer.hidden=YES; }
        @catch (__unused NSException *exception) { return NO; }
        if (!v.hidden || !v.layer.hidden) return NO;
        r.installed=YES;
        objc_setAssociatedObject(v,&AxsHomeBackdropGlassTestFolderChangeKey,r,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (![s.changes containsObject:r]) [s.changes addObject:r];
    }
    return YES;
}
static CGFloat AxsHomeBackdropGlassTestFolderRadius(UIView *root,UIView *material,BOOL icon) {
    CGFloat r=root.layer.cornerRadius;
    if (material && r<=0.0) r=material.layer.cornerRadius;
    if (r<=0.0 && icon) {
        CGRect b=root.bounds;
        CGFloat small=b.size.width<b.size.height?b.size.width:b.size.height;
        CGFloat scaled=small*0x1.ca233a0000000p-3;
        r=scaled>1.0?scaled:14.0; /* original binary64 radius constant */
    }
    if (r<=0.0) r=39.0; /* folder background's recovered 0x69638 default */
    return isfinite(r)?r:0.0;
}
static void AxsHomeBackdropGlassTestFolderCopyAnimations(CALayer *src,CALayer *dst,BOOL cornersOnly) {
    if (!src || !dst) return;
    for (NSString *key in src.animationKeys) {
        if ([dst animationForKey:key]) continue;
        CAAnimation *a=[src animationForKey:key];
        if (!a) continue;
        if (cornersOnly) {
            NSString *path=[a isKindOfClass:CAPropertyAnimation.class]?
                ((CAPropertyAnimation *)a).keyPath:nil;
            if (![key containsString:@"cornerRadius"] && ![path isEqualToString:@"cornerRadius"]) continue;
        }
        @try { CAAnimation *copy=[a copy]; copy.delegate=nil; [dst addAnimation:copy forKey:key]; }
        @catch (__unused NSException *exception) { }
    }
}

static void AxsHomeBackdropGlassTestFolderApply(UIView *root) {
    if (!NSThread.isMainThread || !root) return;
    if (AxsHomeBackdropGlassTestFolderBusy) return;
    AxsHomeBackdropGlassTestFolderBusy=YES;
    @try {
        BOOL icon=AxsHomeBackdropGlassTestOriginalIsKind(root,@"SBFolderIconImageView");
        BOOL background=AxsHomeBackdropGlassTestOriginalIsKind(root,@"SBFolderBackgroundView");
        AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
        if ((!icon&&!background) || !root.window || !settings.enabled || !settings.folderEnabled ||
            !isfinite(root.bounds.size.width) || !isfinite(root.bounds.size.height) ||
            root.bounds.size.width<=1 || root.bounds.size.height<=1 ||
            root.bounds.size.width>4096 || root.bounds.size.height>4096) {
            (void)AxsHomeBackdropGlassTestFolderRemove(root); return;
        }
        AxsHomeBackdropGlassTestFolderState *s=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestFolderStateKey);
        if (s && s.pendingRestore && !AxsHomeBackdropGlassTestFolderRemove(root)) return;
        s=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestFolderStateKey);
        if (!s) {
            s=[AxsHomeBackdropGlassTestFolderState new]; s.root=root; s.window=root.window;
            s.changes=[NSMutableArray array];
            s.glass=[AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:root.bounds];
            if (!s.glass) return;
            s.glass.userInteractionEnabled=NO;
            objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestFolderStateKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (!AxsHomeBackdropGlassTestFolderRoots) AxsHomeBackdropGlassTestFolderRoots=[NSHashTable weakObjectsHashTable];
            [AxsHomeBackdropGlassTestFolderRoots addObject:root];
        }
        NSUInteger budget=512,findBudget=512; BOOL complete=YES;
        UIView *material=AxsHomeBackdropGlassTestFolderFindMaterial(root,8,&findBudget,&complete);
        if (!complete || s.window!=root.window) { (void)AxsHomeBackdropGlassTestFolderRemove(root); return; }
        AxsHomeBackdropGlassTestNativeView *glass=s.glass;
        CGFloat radius=AxsHomeBackdropGlassTestFolderRadius(root,material,icon);
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        @try {
            glass.frame=root.bounds; glass.contentScaleFactor=root.window.screen.scale;
            glass.layer.contentsScale=root.window.screen.scale;
            glass.overrideUserInterfaceStyle=root.traitCollection.userInterfaceStyle;
            glass.layer.cornerRadius=radius; glass.layer.cornerCurve=(material?:root).layer.cornerCurve;
            glass.layer.maskedCorners=(material?:root).layer.maskedCorners; glass.clipsToBounds=YES;
            CGFloat edge=1+22*settings.refractionThickness, strength=40*settings.dispersion;
            BOOL modern=[NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion){17,0,0}];
            glass.refractionHeightOverride=@(edge); glass.refractionStrengthOverride=@(strength);
            glass.blurRadiusOverride=@((modern?4.0:12.0)*settings.blur);
            if (glass.layer.superlayer!=root.layer || root.layer.sublayers.firstObject!=glass.layer) {
                [glass.layer removeFromSuperlayer]; [root.layer insertSublayer:glass.layer atIndex:0];
            }
            [glass axs_homeBackdropUpdateForHost:glass style:1];
            if (![glass axs_homeBackdropNativeReady] ||
                !AxsHomeBackdropGlassTestFolderSuppress(root,s,&budget)) {
                [glass.layer removeFromSuperlayer]; (void)AxsHomeBackdropGlassTestFolderRemove(root); return;
            }
            AxsHomeBackdropGlassTestFolderCopyAnimations(root.layer,glass.layer,NO);
            if (material) AxsHomeBackdropGlassTestFolderCopyAnimations(material.layer,glass.layer,YES);
            glass.layer.cornerRadius=AxsHomeBackdropGlassTestFolderRadius(root,material,icon);
            [glass axs_homeBackdropUpdateForHost:glass style:1];
            if (![glass axs_homeBackdropNativeReady]) {
                [glass.layer removeFromSuperlayer];
                (void)AxsHomeBackdropGlassTestFolderRemove(root);
                return;
            }
        } @catch (__unused NSException *exception) {
            (void)AxsHomeBackdropGlassTestFolderRemove(root);
        } @finally { [CATransaction commit]; }
    } @finally { AxsHomeBackdropGlassTestFolderBusy=NO; }
}

typedef NS_ENUM(NSUInteger,AxsHomeBackdropGlassTestFolderArg){
    AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderArgBool,
    AxsHomeBackdropGlassTestFolderArgCGFloat
};
typedef NS_ENUM(NSUInteger,AxsHomeBackdropGlassTestFolderEventKind){
    AxsHomeBackdropGlassTestFolderEventMaterial,AxsHomeBackdropGlassTestFolderEventIcon,
    AxsHomeBackdropGlassTestFolderEventBackground,AxsHomeBackdropGlassTestFolderEventAnimator
};
typedef struct {
    const char *cls,*sel;
    AxsHomeBackdropGlassTestFolderArg arg;
    AxsHomeBackdropGlassTestFolderEventKind event;
    Class owner; SEL selector; IMP original,replacement; BOOL installed;
} AxsHomeBackdropGlassTestFolderHook;
#define AXS_FOLDER_HOOK(c,s,a,e) {c,s,a,e,Nil,NULL,NULL,NULL,NO}
static AxsHomeBackdropGlassTestFolderHook AxsHomeBackdropGlassTestFolderHooks[]={
    AXS_FOLDER_HOOK("MTMaterialView","setHidden:",AxsHomeBackdropGlassTestFolderArgBool,AxsHomeBackdropGlassTestFolderEventMaterial),
    AXS_FOLDER_HOOK("MTMaterialView","setAlpha:",AxsHomeBackdropGlassTestFolderArgCGFloat,AxsHomeBackdropGlassTestFolderEventMaterial),
    AXS_FOLDER_HOOK("MTMaterialView","layoutSubviews",AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderEventMaterial),
    AXS_FOLDER_HOOK("SBFolderBackgroundView","didMoveToWindow",AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderEventBackground),
    AXS_FOLDER_HOOK("SBFolderBackgroundView","layoutSubviews",AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderEventBackground),
    AXS_FOLDER_HOOK("SBFolderIconImageView","didMoveToWindow",AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderEventIcon),
    AXS_FOLDER_HOOK("SBFolderIconImageView","layoutSubviews",AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderEventIcon),
    AXS_FOLDER_HOOK("SBFolderIconZoomAnimator","_prepareAnimation",AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderEventAnimator),
    AXS_FOLDER_HOOK("SBFolderIconZoomAnimator","_cleanupAnimation",AxsHomeBackdropGlassTestFolderArgNone,AxsHomeBackdropGlassTestFolderEventAnimator)
};
#undef AXS_FOLDER_HOOK
static const NSUInteger AxsHomeBackdropGlassTestFolderHookCount=sizeof(AxsHomeBackdropGlassTestFolderHooks)/sizeof(AxsHomeBackdropGlassTestFolderHooks[0]);
static BOOL AxsHomeBackdropGlassTestFolderSignature(Method method,AxsHomeBackdropGlassTestFolderArg arg) {
    if (!method || method_getNumberOfArguments(method)!=(arg==AxsHomeBackdropGlassTestFolderArgNone?2U:3U)) return NO;
    char ret[32]={0},self[32]={0},cmd[32]={0},value[32]={0};
    method_getReturnType(method,ret,sizeof(ret));method_getArgumentType(method,0,self,sizeof(self));
    method_getArgumentType(method,1,cmd,sizeof(cmd));
    if (ret[0]!='v'||self[0]!='@'||cmd[0]!=':') return NO;
    if (arg==AxsHomeBackdropGlassTestFolderArgNone) return YES;
    method_getArgumentType(method,2,value,sizeof(value));
    while (strchr("rnNoORV",value[0])&&value[0]) memmove(value,value+1,strlen(value));
    return arg==AxsHomeBackdropGlassTestFolderArgBool?
        (value[0]=='B'||value[0]=='c'||value[0]=='C'):
        (sizeof(CGFloat)==sizeof(double)&&strcmp(value,@encode(CGFloat))==0);
}
static UIView *AxsHomeBackdropGlassTestFolderFindClass(UIView *root,Class cls,NSUInteger depth,NSUInteger *budget);
static void AxsHomeBackdropGlassTestFolderEventNow(id object,NSUInteger event) {
    if (!object || AxsHomeBackdropGlassTestFolderDraining) return;
    if (!NSThread.isMainThread) {
        __weak id weakObject=object;
        dispatch_async(dispatch_get_main_queue(),^{ id strong=weakObject;
            if (strong) AxsHomeBackdropGlassTestFolderEventNow(strong,event); }); return;
    }
    if (AxsHomeBackdropGlassTestFolderBusy) return;
    AxsHomeBackdropGlassTestFolderDraining=YES;
    @try {
        UIView *root=nil;
        if (event==AxsHomeBackdropGlassTestFolderEventIcon||event==AxsHomeBackdropGlassTestFolderEventBackground)
            root=[object isKindOfClass:UIView.class]?(UIView *)object:nil;
        else if (event==AxsHomeBackdropGlassTestFolderEventMaterial)
            root=AxsHomeBackdropGlassTestFolderAncestor(object);
        else {
            id target=nil;
            @try { target=[object valueForKey:@"targetIconView"]; } @catch (__unused id exception) { }
            Class cls=NSClassFromString(@"SBFolderIconImageView");
            if ([target isKindOfClass:cls]) root=target;
            else if ([target isKindOfClass:UIView.class]) {
                NSUInteger budget=512;
                root=AxsHomeBackdropGlassTestFolderFindClass(target,cls,8,&budget);
            }
        }
        if (root && AxsHomeBackdropGlassTestFolderRoot(root)) AxsHomeBackdropGlassTestFolderApply(root);
    } @catch (__unused NSException *exception) { }
    @finally { AxsHomeBackdropGlassTestFolderDraining=NO; }
}
static void AxsHomeBackdropGlassTestFolderDispatch(id object,NSUInteger event) {
    if (event==AxsHomeBackdropGlassTestFolderEventMaterial && AxsHomeBackdropGlassTestFolderBusy) return;
    AxsHomeBackdropGlassTestFolderEventNow(object,event);
}
static BOOL AxsHomeBackdropGlassTestFolderInstallOne(AxsHomeBackdropGlassTestFolderHook *slot) {
    if (slot->installed) return YES;
    Class cls=objc_getClass(slot->cls); SEL sel=sel_registerName(slot->sel);
    Method method=cls?class_getInstanceMethod(cls,sel):NULL;
    if (!cls||!method||!AxsHomeBackdropGlassTestFolderSignature(method,slot->arg)) return NO;
    const char *types=method_getTypeEncoding(method); IMP original=method_getImplementation(method);
    if (!types||!original) return NO;
    slot->owner=cls;slot->selector=sel;slot->original=original;
    if (slot->arg==AxsHomeBackdropGlassTestFolderArgNone) {
        slot->replacement=imp_implementationWithBlock(^(__unsafe_unretained id obj){
            ((void(*)(id,SEL))slot->original)(obj,slot->selector);
            AxsHomeBackdropGlassTestFolderDispatch(obj,slot->event);
        });
    } else if (slot->arg==AxsHomeBackdropGlassTestFolderArgBool) {
        slot->replacement=imp_implementationWithBlock(^(__unsafe_unretained id obj,BOOL value){
            ((void(*)(id,SEL,BOOL))slot->original)(obj,slot->selector,value);
            AxsHomeBackdropGlassTestFolderDispatch(obj,slot->event);
        });
    } else {
        slot->replacement=imp_implementationWithBlock(^(__unsafe_unretained id obj,CGFloat value){
            ((void(*)(id,SEL,CGFloat))slot->original)(obj,slot->selector,value);
            AxsHomeBackdropGlassTestFolderDispatch(obj,slot->event);
        });
    }
    if (!slot->replacement) return NO;
    (void)class_replaceMethod(cls,sel,slot->replacement,types);
    Method installed=class_getInstanceMethod(cls,sel);
    if (!installed||method_getImplementation(installed)!=slot->replacement) return NO;
    slot->installed=YES; return YES;
}

static UIView *AxsHomeBackdropGlassTestFolderFindClass(UIView *root,Class cls,NSUInteger depth,NSUInteger *budget) {
    if (!root||!cls||!depth) return nil;
    for (UIView *child in root.subviews.copy) {
        if (!*budget) return nil; --*budget;
        if ([child isKindOfClass:cls]) return child;
        UIView *found=AxsHomeBackdropGlassTestFolderFindClass(child,cls,depth-1,budget);
        if (found) return found;
    }
    return nil;
}
static void AxsHomeBackdropGlassTestFolderScan(UIView *view,NSUInteger *budget) {
    if (!view||!*budget||AxsHomeBackdropGlassTestFolderOwn(view)) return;
    --*budget;
    if (AxsHomeBackdropGlassTestFolderRoot(view)) AxsHomeBackdropGlassTestFolderApply(view);
    for (UIView *child in view.subviews.copy) {
        if (!*budget) break;
        AxsHomeBackdropGlassTestFolderScan(child,budget);
    }
}
static void AxsHomeBackdropGlassTestFolderInstallOnMain(void) {
    if (!NSThread.isMainThread||!AxsHomeBackdropGlassTestFolderEnabled()||
        AxsHomeBackdropGlassTestFolderInstallEvents>=10) return;
    ++AxsHomeBackdropGlassTestFolderInstallEvents;
    if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestFolderHookCount;++i)
        (void)AxsHomeBackdropGlassTestFolderInstallOne(&AxsHomeBackdropGlassTestFolderHooks[i]);
}
void AxsHomeBackdropGlassTestInstallFolderHooks(void) {
    if (NSThread.isMainThread) AxsHomeBackdropGlassTestFolderInstallOnMain();
    else dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestFolderInstallOnMain();});
}
static void AxsHomeBackdropGlassTestRefreshFoldersOnMain(void) {
    if (!NSThread.isMainThread) return;
    AxsHomeBackdropGlassTestFolderInstallOnMain();
    NSArray<UIView *> *roots=AxsHomeBackdropGlassTestFolderRoots.allObjects.copy;
    for (UIView *root in roots) {
        if (!AxsHomeBackdropGlassTestFolderEnabled()||!root.window||!AxsHomeBackdropGlassTestFolderRoot(root))
            (void)AxsHomeBackdropGlassTestFolderRemove(root);
        else AxsHomeBackdropGlassTestFolderApply(root);
    }
    NSUInteger budget=3000;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
            AxsHomeBackdropGlassTestFolderScan(window,&budget);
            if (!budget) return;
        }
    }
}
void AxsHomeBackdropGlassTestRefreshFolders(void) {
    if (NSThread.isMainThread) AxsHomeBackdropGlassTestRefreshFoldersOnMain();
    else dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestRefreshFoldersOnMain();});
}
#undef AXS_FOLDER_HOOK
