#import "AxsIslandFolderLiquidFolder.h"
#import "AxsIslandFolderLiquidPreferences.h"
#import "AxsIslandFolderLiquidNativeView.h"
#import "AxsIslandFolderLiquidOriginalRoutes.h"
#import "AxsIslandFolderLiquidOverlay.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

/* Isolated SpringBoard-only 0x67f4-0x6974 / 0x8418 route adaptation.
 * 0x87f0 owns a UIView at index zero of the exact folder root, NOT a
 * layer-only attachment or an overlay inside its descendant MTMaterialView.
 * Preserve its root-first phase, then 0x8418's material-first reconciliation.
 * 0x8028 / 0x81a0 now bound icon corner synchronization to one shared,
 * weak-animator display link, with 0x413c's strict >2-second timeout.
 * No App Library category pods, full-screen Home or global UIView hooks.
 * The unrelated controller-background weighting preference is not implemented. */
static char AxsIslandFolderLiquidFolderStateKey;
static char AxsIslandFolderLiquidFolderChangeKey;
static BOOL AxsIslandFolderLiquidFolderBusy;
static BOOL AxsIslandFolderLiquidFolderDraining;
static NSUInteger AxsIslandFolderLiquidFolderInstallEvents;
static NSHashTable<UIView *> *AxsIslandFolderLiquidFolderRoots;
static NSHashTable<UIView *> *AxsIslandFolderLiquidFolderPending;

/* A UIView now owns the layer attachment. Remove BOTH before dropping its
 * root-owned state; a failed detach must keep that owner/journal for retry. */
static BOOL AxsIslandFolderLiquidFolderDetach(AxsIslandFolderLiquidNativeView *glass) {
    if (!glass) return YES;
    BOOL complete=YES;
    @try { [glass removeFromSuperview]; }
    @catch (__unused NSException *exception) { complete=NO; }
    @try { [glass.layer removeFromSuperlayer]; }
    @catch (__unused NSException *exception) { complete=NO; }
    return complete && !glass.superview && !glass.layer.superlayer;
}

@interface AxsIslandFolderLiquidFolderChange : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic,weak) CALayer *layer;
@property(nonatomic) BOOL beforeHidden;
@property(nonatomic) BOOL beforeLayerHidden;
@property(nonatomic) BOOL installed;
@end
@implementation AxsIslandFolderLiquidFolderChange
@end
@interface AxsIslandFolderLiquidFolderState : NSObject
@property(nonatomic,weak) UIView *root;
@property(nonatomic,weak) UIWindow *window;
@property(nonatomic,strong) AxsIslandFolderLiquidNativeView *glass;
@property(nonatomic,strong) NSMutableArray<AxsIslandFolderLiquidFolderChange *> *changes;
@property(nonatomic) BOOL pendingRestore;
@end
@implementation AxsIslandFolderLiquidFolderState
- (void)dealloc { (void)AxsIslandFolderLiquidFolderDetach(_glass); }
@end

static BOOL AxsIslandFolderLiquidFolderEnabled(void) {
    AxsIslandFolderLiquidSettings s=AxsIslandFolderLiquidCurrentSettings();
    return s.enabled && s.folderEnabled;
}
static BOOL AxsIslandFolderLiquidFolderOwn(id object) {
    return object && [NSStringFromClass(object_getClass(object))
        hasPrefix:@"AxsIslandFolderLiquid"];
}
static BOOL AxsIslandFolderLiquidFolderRoot(UIView *view) {
    return AxsIslandFolderLiquidOriginalIsKind(view,@"SBFolderIconImageView") ||
        AxsIslandFolderLiquidOriginalIsKind(view,@"SBFolderBackgroundView");
}
/* c198/c1f8: exclude self, next eight icon / six background ancestors. */
static UIView *AxsIslandFolderLiquidFolderAncestor(UIView *view) {
    UIView *cursor=view;
    for (NSUInteger i=0;i<6 && cursor;++i) {
        cursor=cursor.superview;
        if (AxsIslandFolderLiquidOriginalIsKind(cursor,@"SBFolderBackgroundView")) return cursor;
    }
    cursor=view;
    for (NSUInteger i=0;i<8 && cursor;++i) {
        cursor=cursor.superview;
        if (AxsIslandFolderLiquidOriginalIsKind(cursor,@"SBFolderIconImageView")) return cursor;
    }
    return nil;
}
static BOOL AxsIslandFolderLiquidFolderMaterial(UIView *view) {
    return AxsIslandFolderLiquidOriginalIsKind(view,@"MTMaterialView");
}
static void AxsIslandFolderLiquidFolderApply(UIView *root);
static void AxsIslandFolderLiquidFolderApplyWithIconRadius(UIView *root,CGFloat iconRadius);
static UIView *AxsIslandFolderLiquidFolderFindClass(UIView *root,Class cls,NSUInteger depth,NSUInteger *budget);

/* 0x4218 / 0x8294: target itself, then child-first descendant DFS, depth 8.
 * Keep the existing 512-node safety budget and catch arbitrary KVC throws. */
static UIView *AxsIslandFolderLiquidFolderIconForAnimator(id animator) {
    Class cls=NSClassFromString(@"SBFolderIconImageView");
    if (!animator || !cls) return nil;
    @try {
        id target=[animator valueForKey:@"targetIconView"];
        if ([target isKindOfClass:cls]) return target;
        if ([target isKindOfClass:UIView.class]) {
            NSUInteger budget=512;
            return AxsIslandFolderLiquidFolderFindClass(target,cls,8,&budget);
        }
    } @catch (__unused id exception) { }
    return nil;
}
/* 0x4318: two bounds reads, comparison (not fmin), exact binary64 constant. */
static CGFloat AxsIslandFolderLiquidFolderIconRadius(UIView *icon) {
    CGFloat width=[icon bounds].size.width, height=[icon bounds].size.height;
    CGFloat smaller=width<height?width:height;
    CGFloat scaled=smaller*0x1.ca233a0000000p-3;
    return scaled>1.0?scaled:14.0;
}
static void AxsIslandFolderLiquidFolderApplyIconCorner(UIView *icon) {
    if (!NSThread.isMainThread || !icon || !AxsIslandFolderLiquidFolderEnabled() ||
        AxsIslandFolderLiquidFolderBusy || AxsIslandFolderLiquidFolderDraining) return;
    AxsIslandFolderLiquidFolderDraining=YES;
    @try {
        AxsIslandFolderLiquidFolderApplyWithIconRadius(icon,AxsIslandFolderLiquidFolderIconRadius(icon));
    } @finally { AxsIslandFolderLiquidFolderDraining=NO; }
}

@interface AxsIslandFolderLiquidFolderIconCornerDriver : NSObject
@property(nonatomic,weak) id animator;
@property(nonatomic,strong) CADisplayLink *link;
@property(nonatomic) CFTimeInterval startTime;
- (void)axs_islandFolderLiquidFolderTick:(CADisplayLink *)sender;
@end
@implementation AxsIslandFolderLiquidFolderIconCornerDriver
/* 0x413c: apply only while attached; timeout ALWAYS runs, even after a failed
 * lookup/window check/throw. Invalidate the stored link, never sender. */
- (void)axs_islandFolderLiquidFolderTick:(CADisplayLink *)sender {
    (void)sender;
    @try {
        if (!AxsIslandFolderLiquidFolderEnabled()) {
            [self.link invalidate]; self.link=nil; self.animator=nil;
        } else {
            UIView *icon=AxsIslandFolderLiquidFolderIconForAnimator(self.animator);
            if (icon.window) AxsIslandFolderLiquidFolderApplyIconCorner(icon);
        }
    } @catch (__unused id exception) { }
    @finally {
        if (CACurrentMediaTime()-self.startTime>2.0) {
            [self.link invalidate]; self.link=nil;
        }
    }
}
@end
/* Original shared driver at 0x89928, not one timer per folder/root. */
static AxsIslandFolderLiquidFolderIconCornerDriver *AxsIslandFolderLiquidFolderCornerDriver;
static void AxsIslandFolderLiquidFolderStopCornerDriver(void) {
    [AxsIslandFolderLiquidFolderCornerDriver.link invalidate];
    AxsIslandFolderLiquidFolderCornerDriver.link=nil;
    AxsIslandFolderLiquidFolderCornerDriver.animator=nil;
}
static void AxsIslandFolderLiquidFolderAnimatorEvent(id animator,BOOL cleanup) {
    if (!NSThread.isMainThread) {
        __weak id weakAnimator=animator;
        dispatch_async(dispatch_get_main_queue(),^{
            AxsIslandFolderLiquidFolderAnimatorEvent(weakAnimator,cleanup);
        });
        return;
    }
    /* Cancel first even on repeated/disabled prepares or reentrant cleanup.
     * 0x81a0 stops, final-applies the argument's target, THEN calls original. */
    AxsIslandFolderLiquidFolderStopCornerDriver();
    if (!animator || !AxsIslandFolderLiquidFolderEnabled()) return;
    @try {
        if (cleanup) {
            AxsIslandFolderLiquidFolderApplyIconCorner(AxsIslandFolderLiquidFolderIconForAnimator(animator));
            return;
        }
        /* 0x8028 runs AFTER original prepare: weak animator, immediate apply,
         * fresh start time, one link in the main run loop's common modes. */
        if (!AxsIslandFolderLiquidFolderCornerDriver)
            AxsIslandFolderLiquidFolderCornerDriver=[AxsIslandFolderLiquidFolderIconCornerDriver new];
        AxsIslandFolderLiquidFolderCornerDriver.animator=animator;
        AxsIslandFolderLiquidFolderApplyIconCorner(AxsIslandFolderLiquidFolderIconForAnimator(animator));
        AxsIslandFolderLiquidFolderCornerDriver.startTime=CACurrentMediaTime();
        AxsIslandFolderLiquidFolderCornerDriver.link=[CADisplayLink
            displayLinkWithTarget:AxsIslandFolderLiquidFolderCornerDriver
            selector:@selector(axs_islandFolderLiquidFolderTick:)];
        [AxsIslandFolderLiquidFolderCornerDriver.link addToRunLoop:NSRunLoop.mainRunLoop
            forMode:NSRunLoopCommonModes];
    } @catch (__unused id exception) { AxsIslandFolderLiquidFolderStopCornerDriver(); }
}

/* Safety adaptation of 0x8418's stop-at-material LIFO hide. Never hide a
 * material carrying foreground, another routed host, or unknown layer contents.
 * Budget exhaustion is unsafe, not permission to hide an unvisited subtree. */
static BOOL AxsIslandFolderLiquidFolderForeground(CALayer *layer,NSUInteger *budget) {
    if (!layer) return NO;
    if (!*budget) return YES;
    --*budget;
    id owner=layer.delegate;
    if (AxsIslandFolderLiquidFolderOwn(owner)) return NO;
    if ([owner isKindOfClass:UIView.class]) {
        UIView *view=owner;
        NSString *name=NSStringFromClass(object_getClass(view));
        if ([view isKindOfClass:UILabel.class] || [view isKindOfClass:UIImageView.class] ||
            [view isKindOfClass:UIControl.class] || [view isKindOfClass:UITextView.class] ||
            [name containsString:@"Glyph"] || [name containsString:@"Icon"] ||
            [name containsString:@"Hosting"] || AxsIslandFolderLiquidFolderRoot(view) ||
            AxsIslandFolderLiquidOriginalRouteForHost(view)!=AxsIslandFolderLiquidOriginalRouteNone)
            return YES;
    }
    if (layer.contents) return YES;
    for (CALayer *child in layer.sublayers.copy)
        if (AxsIslandFolderLiquidFolderForeground(child,budget)) return YES;
    return NO;
}
static UIView *AxsIslandFolderLiquidFolderFindMaterial(UIView *view,NSUInteger depth,
        NSUInteger *budget,BOOL *complete) {
    if (!view || !depth) return nil;
    for (UIView *child in view.subviews.copy) {
        if (!*budget) { *complete=NO; return nil; }
        --*budget;
        if (AxsIslandFolderLiquidFolderOwn(child)) continue;
        if (AxsIslandFolderLiquidFolderMaterial(child)) return child;
        UIView *match=AxsIslandFolderLiquidFolderFindMaterial(child,depth-1,budget,complete);
        if (match || !*complete) return match;
    }
    return nil;
}
static BOOL AxsIslandFolderLiquidFolderRestoreChange(AxsIslandFolderLiquidFolderChange *r) {
    UIView *view=r.view;
    if (!r.installed || !view) { r.installed=NO; return YES; }
    if (objc_getAssociatedObject(view,&AxsIslandFolderLiquidFolderChangeKey)!=r || view.layer!=r.layer) {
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
        objc_setAssociatedObject(view,&AxsIslandFolderLiquidFolderChangeKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return YES;
    } @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsIslandFolderLiquidFolderRemove(UIView *root) {
    AxsIslandFolderLiquidFolderState *s=objc_getAssociatedObject(root,&AxsIslandFolderLiquidFolderStateKey);
    if (!s) return YES;
    BOOL complete=AxsIslandFolderLiquidFolderDetach(s.glass);
    for (AxsIslandFolderLiquidFolderChange *r in s.changes.reverseObjectEnumerator)
        if (!AxsIslandFolderLiquidFolderRestoreChange(r)) complete=NO;
    s.pendingRestore=!complete;
    if (complete) {
        objc_setAssociatedObject(root,&AxsIslandFolderLiquidFolderStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsIslandFolderLiquidFolderRoots removeObject:root];
    }
    return complete;
}

static BOOL AxsIslandFolderLiquidFolderSuppress(UIView *root,
        AxsIslandFolderLiquidFolderState *s,NSUInteger *budget,BOOL apply) {
    NSMutableArray<UIView *> *materials=[NSMutableArray array];
    NSMutableArray<UIView *> *stack=[NSMutableArray arrayWithArray:root.subviews];
    while (stack.count) {
        if (!*budget) return NO;
        --*budget;
        UIView *v=stack.lastObject; [stack removeLastObject];
        if (AxsIslandFolderLiquidFolderOwn(v)) continue;
        if (AxsIslandFolderLiquidFolderMaterial(v)) [materials addObject:v];
        else [stack addObjectsFromArray:v.subviews.copy]; /* original stops at MTMaterialView */
    }
    NSMutableSet *live=[NSMutableSet setWithArray:materials];
    if (!apply) {
        for (UIView *v in materials) {
            NSUInteger layerBudget=512;
            if (AxsIslandFolderLiquidFolderForeground(v.layer,&layerBudget)) return NO;
        }
        return YES;
    }
    for (AxsIslandFolderLiquidFolderChange *r in s.changes.copy) {
        UIView *v=r.view;
        if (!v || ![live containsObject:v]) {
            if (!AxsIslandFolderLiquidFolderRestoreChange(r)) return NO;
            [s.changes removeObject:r];
        }
    }
    for (UIView *v in materials) {
        CALayer *layer=v.layer;
        AxsIslandFolderLiquidFolderChange *r=objc_getAssociatedObject(v,&AxsIslandFolderLiquidFolderChangeKey);
        NSUInteger layerBudget=512;
        if (AxsIslandFolderLiquidFolderForeground(layer,&layerBudget)) {
            /* Fail closed for the WHOLE folder instance. Retain the journal
             * so Remove can compare-before-write restore every stock material;
             * never leave stock visible behind an active glass view. */
            return NO;
        }
        if (r && r.installed && v.hidden && layer.hidden) continue;
        BOOL before=v.hidden, layerBefore=v.layer.hidden;
        if (!r) { r=[AxsIslandFolderLiquidFolderChange new]; r.view=v; r.layer=v.layer;
            r.beforeHidden=before; r.beforeLayerHidden=layerBefore; }
        @try { r.installed=YES; if (![s.changes containsObject:r]) [s.changes addObject:r]; objc_setAssociatedObject(v,&AxsIslandFolderLiquidFolderChangeKey,r,OBJC_ASSOCIATION_RETAIN_NONATOMIC); v.hidden=YES; if (v.layer!=r.layer) return NO; r.layer.hidden=YES; }
        @catch (__unused NSException *exception) { return NO; }
        if (!v.hidden || !v.layer.hidden) return NO;
        r.installed=YES;
        objc_setAssociatedObject(v,&AxsIslandFolderLiquidFolderChangeKey,r,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (![s.changes containsObject:r]) [s.changes addObject:r];
    }
    return YES;
}
static CGFloat AxsIslandFolderLiquidFolderRadius(UIView *root,UIView *material,BOOL icon,CGFloat iconRadius) {
    CGFloat r=root.layer.cornerRadius;
    if (material && r<=0.0) r=material.layer.cornerRadius;
    /* 0x87f0's requested radius is fallback-only: never replace the stock
     * root/material corner when it is already positive. */
    if (r<=0.0 && icon) {
        if (isfinite(iconRadius) && iconRadius>0.0) r=iconRadius;
        else {
            CGRect b=root.bounds;
            CGFloat small=b.size.width<b.size.height?b.size.width:b.size.height;
            CGFloat scaled=small*0x1.ca233a0000000p-3;
            r=scaled>1.0?scaled:14.0; /* original binary64 radius constant */
        }
    }
    if (r<=0.0) r=39.0; /* folder background's recovered 0x69638 default */
    return isfinite(r)?r:0.0;
}
static CGFloat AxsIslandFolderLiquidFolderSettledRadius(UIView *root,UIView *material,BOOL icon,CGFloat iconRadius) {
    /* A positive material corner always wins, just as in 0x8418. */
    CGFloat r=material.layer.cornerRadius;
    if (r<=0.0) r=root.layer.cornerRadius;
    if (r<=0.0 && icon) {
        if (isfinite(iconRadius) && iconRadius>0.0) r=iconRadius;
        else {
            CGRect b=root.bounds;
            CGFloat small=b.size.width<b.size.height?b.size.width:b.size.height;
            CGFloat scaled=small*0x1.ca233a0000000p-3;
            r=scaled>1.0?scaled:14.0;
        }
    }
    if (r<=0.0) r=39.0;
    return isfinite(r)?r:0.0;
}
static void AxsIslandFolderLiquidFolderCopyAnimations(CALayer *src,CALayer *dst,BOOL cornersOnly) {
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

static void AxsIslandFolderLiquidFolderApply(UIView *root) {
    AxsIslandFolderLiquidFolderApplyWithIconRadius(root,0.0);
}
static void AxsIslandFolderLiquidFolderApplyWithIconRadius(UIView *root,CGFloat iconRadius) {
    if (!NSThread.isMainThread || !root) return;
    if (AxsIslandFolderLiquidFolderBusy) return;
    AxsIslandFolderLiquidFolderBusy=YES;
    @try {
        BOOL icon=AxsIslandFolderLiquidOriginalIsKind(root,@"SBFolderIconImageView");
        BOOL background=AxsIslandFolderLiquidOriginalIsKind(root,@"SBFolderBackgroundView");
        AxsIslandFolderLiquidSettings settings=AxsIslandFolderLiquidCurrentSettings();
        if ((!icon&&!background) || !root.window || !settings.enabled || !settings.folderEnabled ||
            !isfinite(root.bounds.size.width) || !isfinite(root.bounds.size.height) ||
            root.bounds.size.width<=1 || root.bounds.size.height<=1 ||
            root.bounds.size.width>4096 || root.bounds.size.height>4096) {
            (void)AxsIslandFolderLiquidFolderRemove(root); return;
        }
        AxsIslandFolderLiquidFolderState *s=objc_getAssociatedObject(root,&AxsIslandFolderLiquidFolderStateKey);
        if (s && s.pendingRestore && !AxsIslandFolderLiquidFolderRemove(root)) return;
        s=objc_getAssociatedObject(root,&AxsIslandFolderLiquidFolderStateKey);
        if (!s) {
            s=[AxsIslandFolderLiquidFolderState new]; s.root=root; s.window=root.window;
            s.changes=[NSMutableArray array];
            s.glass=[AxsIslandFolderLiquidNativeView axs_homeBackdropCreateWithFrame:root.bounds];
            if (!s.glass) return;
            s.glass.userInteractionEnabled=NO;
            objc_setAssociatedObject(root,&AxsIslandFolderLiquidFolderStateKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (!AxsIslandFolderLiquidFolderRoots) AxsIslandFolderLiquidFolderRoots=[NSHashTable weakObjectsHashTable];
            [AxsIslandFolderLiquidFolderRoots addObject:root];
        }
        NSUInteger budget=512,findBudget=512; BOOL complete=YES;
        UIView *material=AxsIslandFolderLiquidFolderFindMaterial(root,8,&findBudget,&complete);
        if (!complete || s.window!=root.window) { (void)AxsIslandFolderLiquidFolderRemove(root); return; }
        NSUInteger preflightBudget=512;
        if (!AxsIslandFolderLiquidFolderSuppress(root,s,&preflightBudget,NO)) {
            (void)AxsIslandFolderLiquidFolderRemove(root); return;
        }
        AxsIslandFolderLiquidNativeView *glass=s.glass;
        CGFloat visibleAlpha=glass.alpha;
        CGFloat radius=AxsIslandFolderLiquidFolderRadius(root,material,icon,iconRadius);
        UIView *visualSource=material?:root;
        BOOL phaseReady=NO;
        @try {
            [CATransaction begin]; [CATransaction setDisableActions:YES];
            @try {
                /* Keep the owned glass closed through setup and the
                 * foreground-safe native suppression, without animating it. */
                glass.hidden=YES; glass.alpha=0.0;
                glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
                glass.frame=root.bounds; glass.contentScaleFactor=root.window.screen.scale;
                glass.layer.contentsScale=root.window.screen.scale;
                glass.overrideUserInterfaceStyle=root.traitCollection.userInterfaceStyle;
                glass.layer.cornerRadius=radius; glass.layer.cornerCurve=visualSource.layer.cornerCurve;
                glass.layer.maskedCorners=visualSource.layer.maskedCorners; glass.clipsToBounds=YES;
                CGFloat edge=1+22*settings.refractionThickness, strength=40*settings.dispersion;
                BOOL modern=[NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion){17,0,0}];
                glass.refractionHeightOverride=@(edge); glass.refractionStrengthOverride=@(strength);
                glass.blurRadiusOverride=@((modern?4.0:12.0)*settings.blur);
                if (glass.superview!=root || root.subviews.firstObject!=glass ||
                    glass.layer.superlayer!=root.layer || root.layer.sublayers.firstObject!=glass.layer) {
                    /* 0x87f0 owns a UIView at root.subviews[0], not a bare
                     * CALayer; detach any legacy layer-only attachment. */
                    [glass removeFromSuperview]; [glass.layer removeFromSuperlayer];
                    [root insertSubview:glass atIndex:0];
                }
                if (glass.superview==root && root.subviews.firstObject==glass &&
                    glass.layer.superlayer==root.layer && root.layer.sublayers.firstObject==glass.layer) {
                    /* 0x87f0: root ALL animations, material corner subset,
                     * then native update. Copies preserve CA timing but have
                     * nil delegates so no duplicate completion callbacks. */
                    AxsIslandFolderLiquidFolderCopyAnimations(root.layer,glass.layer,NO);
                    if (material) AxsIslandFolderLiquidFolderCopyAnimations(material.layer,glass.layer,YES);
                    [glass axs_homeBackdropUpdateForHost:glass style:1];
                    phaseReady=[glass axs_homeBackdropNativeReady];
                }
            } @finally { [CATransaction commit]; }
            if (!phaseReady) { (void)AxsIslandFolderLiquidFolderRemove(root); return; }

            /* 0x8418 second phase: material radius wins; copy its complete
             * animation set plus corner subset, properties and alpha, update. */
            phaseReady=NO;
            [CATransaction begin]; [CATransaction setDisableActions:YES];
            @try {
                if (material) {
                    glass.layer.cornerRadius=AxsIslandFolderLiquidFolderSettledRadius(root,material,icon,iconRadius);
                    glass.layer.maskedCorners=material.layer.maskedCorners;
                    glass.layer.cornerCurve=material.layer.cornerCurve;
                    if (glass.alpha!=material.alpha) glass.alpha=material.alpha;
                    visibleAlpha=material.alpha;
                    glass.alpha=0.0;
                    AxsIslandFolderLiquidFolderCopyAnimations(material.layer,glass.layer,NO);
                    AxsIslandFolderLiquidFolderCopyAnimations(material.layer,glass.layer,YES);
                } else {
                    glass.layer.cornerRadius=AxsIslandFolderLiquidFolderSettledRadius(root,nil,icon,iconRadius);
                }
                [glass axs_homeBackdropUpdateForHost:glass style:1];
                phaseReady=[glass axs_homeBackdropNativeReady];
            } @finally { [CATransaction commit]; }
            if (!phaseReady || !AxsIslandFolderLiquidFolderSuppress(root,s,&budget,YES)) {
                (void)AxsIslandFolderLiquidFolderRemove(root); return;
            }
            [CATransaction begin]; [CATransaction setDisableActions:YES];
            @try { glass.hidden=NO; glass.alpha=visibleAlpha; }
            @finally { [CATransaction commit]; }
        } @catch (__unused NSException *exception) {
            (void)AxsIslandFolderLiquidFolderRemove(root);
        }
    } @finally { AxsIslandFolderLiquidFolderBusy=NO; }
}

typedef NS_ENUM(NSUInteger,AxsIslandFolderLiquidFolderArg){
    AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderArgBool,
    AxsIslandFolderLiquidFolderArgCGFloat
};
typedef NS_ENUM(NSUInteger,AxsIslandFolderLiquidFolderEventKind){
    AxsIslandFolderLiquidFolderEventMaterial,AxsIslandFolderLiquidFolderEventIcon,
    AxsIslandFolderLiquidFolderEventBackground,AxsIslandFolderLiquidFolderEventAnimator,
    AxsIslandFolderLiquidFolderEventAnimatorCleanup
};
typedef struct {
    const char *cls,*sel;
    AxsIslandFolderLiquidFolderArg arg;
    AxsIslandFolderLiquidFolderEventKind event;
    Class owner; SEL selector; IMP original,replacement; BOOL installed;
} AxsIslandFolderLiquidFolderHook;
#define AXS_FOLDER_HOOK(c,s,a,e) {c,s,a,e,Nil,NULL,NULL,NULL,NO}
static AxsIslandFolderLiquidFolderHook AxsIslandFolderLiquidFolderHooks[]={
    AXS_FOLDER_HOOK("MTMaterialView","setHidden:",AxsIslandFolderLiquidFolderArgBool,AxsIslandFolderLiquidFolderEventMaterial),
    AXS_FOLDER_HOOK("MTMaterialView","setAlpha:",AxsIslandFolderLiquidFolderArgCGFloat,AxsIslandFolderLiquidFolderEventMaterial),
    AXS_FOLDER_HOOK("MTMaterialView","layoutSubviews",AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderEventMaterial),
    AXS_FOLDER_HOOK("SBFolderBackgroundView","didMoveToWindow",AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderEventBackground),
    AXS_FOLDER_HOOK("SBFolderBackgroundView","layoutSubviews",AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderEventBackground),
    AXS_FOLDER_HOOK("SBFolderIconImageView","didMoveToWindow",AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderEventIcon),
    AXS_FOLDER_HOOK("SBFolderIconImageView","layoutSubviews",AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderEventIcon),
    AXS_FOLDER_HOOK("SBFolderIconZoomAnimator","_prepareAnimation",AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderEventAnimator),
    AXS_FOLDER_HOOK("SBFolderIconZoomAnimator","_cleanupAnimation",AxsIslandFolderLiquidFolderArgNone,AxsIslandFolderLiquidFolderEventAnimatorCleanup)
};
#undef AXS_FOLDER_HOOK
static const NSUInteger AxsIslandFolderLiquidFolderHookCount=sizeof(AxsIslandFolderLiquidFolderHooks)/sizeof(AxsIslandFolderLiquidFolderHooks[0]);
static BOOL AxsIslandFolderLiquidFolderSignature(Method method,AxsIslandFolderLiquidFolderArg arg) {
    if (!method || method_getNumberOfArguments(method)!=(arg==AxsIslandFolderLiquidFolderArgNone?2U:3U)) return NO;
    char ret[32]={0},self[32]={0},cmd[32]={0},value[32]={0};
    method_getReturnType(method,ret,sizeof(ret));method_getArgumentType(method,0,self,sizeof(self));
    method_getArgumentType(method,1,cmd,sizeof(cmd));
    if (ret[0]!='v'||self[0]!='@'||cmd[0]!=':') return NO;
    if (arg==AxsIslandFolderLiquidFolderArgNone) return YES;
    method_getArgumentType(method,2,value,sizeof(value));
    while (strchr("rnNoORV",value[0])&&value[0]) memmove(value,value+1,strlen(value));
    return arg==AxsIslandFolderLiquidFolderArgBool?
        (value[0]=='B'||value[0]=='c'||value[0]=='C'):
        (sizeof(CGFloat)==sizeof(double)&&strcmp(value,@encode(CGFloat))==0);
}
static UIView *AxsIslandFolderLiquidFolderFindClass(UIView *root,Class cls,NSUInteger depth,NSUInteger *budget);
static void AxsIslandFolderLiquidFolderEventNow(id object,NSUInteger event) {
    if (!object || AxsIslandFolderLiquidFolderDraining) return;
    if (!NSThread.isMainThread) {
        __weak id weakObject=object;
        dispatch_async(dispatch_get_main_queue(),^{ id strong=weakObject;
            if (strong) AxsIslandFolderLiquidFolderEventNow(strong,event); }); return;
    }
    if (event==AxsIslandFolderLiquidFolderEventAnimator ||
        event==AxsIslandFolderLiquidFolderEventAnimatorCleanup) {
        AxsIslandFolderLiquidFolderAnimatorEvent(object,
            event==AxsIslandFolderLiquidFolderEventAnimatorCleanup);
        return;
    }
    if (AxsIslandFolderLiquidFolderBusy) return;
    AxsIslandFolderLiquidFolderDraining=YES;
    @try {
        UIView *root=nil;
        if (event==AxsIslandFolderLiquidFolderEventIcon||event==AxsIslandFolderLiquidFolderEventBackground)
            root=[object isKindOfClass:UIView.class]?(UIView *)object:nil;
        else if (event==AxsIslandFolderLiquidFolderEventMaterial)
            root=AxsIslandFolderLiquidFolderAncestor(object);
        else {
            id target=nil;
            @try { target=[object valueForKey:@"targetIconView"]; } @catch (__unused id exception) { }
            Class cls=NSClassFromString(@"SBFolderIconImageView");
            if ([target isKindOfClass:cls]) root=target;
            else if ([target isKindOfClass:UIView.class]) {
                NSUInteger budget=512;
                root=AxsIslandFolderLiquidFolderFindClass(target,cls,8,&budget);
            }
        }
        if (root && AxsIslandFolderLiquidFolderRoot(root)) AxsIslandFolderLiquidFolderApply(root);
    } @catch (__unused NSException *exception) { }
    @finally { AxsIslandFolderLiquidFolderDraining=NO; }
}
static void AxsIslandFolderLiquidFolderDispatch(id object,NSUInteger event) {
    if (event==AxsIslandFolderLiquidFolderEventMaterial && AxsIslandFolderLiquidFolderBusy) return;
    AxsIslandFolderLiquidFolderEventNow(object,event);
}
static BOOL AxsIslandFolderLiquidFolderInstallOne(AxsIslandFolderLiquidFolderHook *slot) {
    if (slot->installed) return YES;
    Class cls=objc_getClass(slot->cls); SEL sel=sel_registerName(slot->sel);
    Method method=cls?class_getInstanceMethod(cls,sel):NULL;
    if (!cls||!method||!AxsIslandFolderLiquidFolderSignature(method,slot->arg)) return NO;
    const char *types=method_getTypeEncoding(method); IMP original=method_getImplementation(method);
    if (!types||!original) return NO;
    slot->owner=cls;slot->selector=sel;slot->original=original;
    if (slot->arg==AxsIslandFolderLiquidFolderArgNone) {
        slot->replacement=imp_implementationWithBlock(^(__unsafe_unretained id obj){
            BOOL cleanup=slot->event==AxsIslandFolderLiquidFolderEventAnimatorCleanup;
            /* Liquidify 0x81a0 reads/synchronizes targetIconView BEFORE the
             * original cleanup invalidates transition state. Prepare remains
             * the ordinary original-then-reconcile sequence. */
            if (cleanup) AxsIslandFolderLiquidFolderDispatch(obj,slot->event);
            ((void(*)(id,SEL))slot->original)(obj,slot->selector);
            if (!cleanup) AxsIslandFolderLiquidFolderDispatch(obj,slot->event);
        });
    } else if (slot->arg==AxsIslandFolderLiquidFolderArgBool) {
        slot->replacement=imp_implementationWithBlock(^(__unsafe_unretained id obj,BOOL value){
            ((void(*)(id,SEL,BOOL))slot->original)(obj,slot->selector,value);
            AxsIslandFolderLiquidFolderDispatch(obj,slot->event);
        });
    } else {
        slot->replacement=imp_implementationWithBlock(^(__unsafe_unretained id obj,CGFloat value){
            ((void(*)(id,SEL,CGFloat))slot->original)(obj,slot->selector,value);
            AxsIslandFolderLiquidFolderDispatch(obj,slot->event);
        });
    }
    if (!slot->replacement) return NO;
    /* class_addMethod materializes an inherited selector on the exact target
     * class; only replace a method already owned by that class. */
    if (!class_addMethod(cls,sel,slot->replacement,types))
        (void)class_replaceMethod(cls,sel,slot->replacement,types);
    Method installed=class_getInstanceMethod(cls,sel);
    if (!installed||method_getImplementation(installed)!=slot->replacement) return NO;
    slot->installed=YES; return YES;
}

static UIView *AxsIslandFolderLiquidFolderFindClass(UIView *root,Class cls,NSUInteger depth,NSUInteger *budget) {
    if (!root||!cls||!depth) return nil;
    for (UIView *child in root.subviews.copy) {
        if (!*budget) return nil; --*budget;
        if ([child isKindOfClass:cls]) return child;
        UIView *found=AxsIslandFolderLiquidFolderFindClass(child,cls,depth-1,budget);
        if (found) return found;
    }
    return nil;
}
static void AxsIslandFolderLiquidFolderScan(UIView *view,NSUInteger *budget) {
    if (!view||!*budget||AxsIslandFolderLiquidFolderOwn(view)) return;
    --*budget;
    if (AxsIslandFolderLiquidFolderRoot(view)) AxsIslandFolderLiquidFolderApply(view);
    for (UIView *child in view.subviews.copy) {
        if (!*budget) break;
        AxsIslandFolderLiquidFolderScan(child,budget);
    }
}
static void AxsIslandFolderLiquidFolderInstallOnMain(void) {
    if (!NSThread.isMainThread||!AxsIslandFolderLiquidFolderEnabled()||
        AxsIslandFolderLiquidFolderInstallEvents>=10) return;
    ++AxsIslandFolderLiquidFolderInstallEvents;
    if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    for (NSUInteger i=0;i<AxsIslandFolderLiquidFolderHookCount;++i)
        (void)AxsIslandFolderLiquidFolderInstallOne(&AxsIslandFolderLiquidFolderHooks[i]);
}
void AxsIslandFolderLiquidInstallFolderHooks(void) {
    if (NSThread.isMainThread) AxsIslandFolderLiquidFolderInstallOnMain();
    else dispatch_async(dispatch_get_main_queue(),^{AxsIslandFolderLiquidFolderInstallOnMain();});
}
static void AxsIslandFolderLiquidRefreshFoldersOnMain(void) {
    if (!NSThread.isMainThread) return;
    if (!AxsIslandFolderLiquidFolderEnabled()) AxsIslandFolderLiquidFolderStopCornerDriver();
    AxsIslandFolderLiquidFolderInstallOnMain();
    NSArray<UIView *> *roots=AxsIslandFolderLiquidFolderRoots.allObjects.copy;
    for (UIView *root in roots) {
        if (!AxsIslandFolderLiquidFolderEnabled()||!root.window||!AxsIslandFolderLiquidFolderRoot(root))
            (void)AxsIslandFolderLiquidFolderRemove(root);
        else AxsIslandFolderLiquidFolderApply(root);
    }
    NSUInteger budget=3000;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
            AxsIslandFolderLiquidFolderScan(window,&budget);
            if (!budget) return;
        }
    }
}
void AxsIslandFolderLiquidRefreshFolders(void) {
    if (NSThread.isMainThread) AxsIslandFolderLiquidRefreshFoldersOnMain();
    else dispatch_async(dispatch_get_main_queue(),^{AxsIslandFolderLiquidRefreshFoldersOnMain();});
}
#undef AXS_FOLDER_HOOK
