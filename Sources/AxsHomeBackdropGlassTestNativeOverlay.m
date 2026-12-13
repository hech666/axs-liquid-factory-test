#import "AxsHomeBackdropGlassTestOverlay.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

/* rh8: live Core Animation material. No bitmap capture, display link or GPU timer. */
typedef NS_ENUM(NSInteger, AxsHomeBackdropGlassTestNativeRoute) {
    AxsHomeBackdropGlassTestNativeNone, AxsHomeBackdropGlassTestNativeDock,
    AxsHomeBackdropGlassTestNativeNotification, AxsHomeBackdropGlassTestNativeQuick,
    AxsHomeBackdropGlassTestNativeSearch
};
static char AxsHomeBackdropGlassTestNativeStateKey;
static char AxsHomeBackdropGlassTestNativeBusyKey;
extern char AxsHomeBackdropGlassTestNativeAnimationTokenMapKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestNativeHosts;

static BOOL AxsHomeBackdropGlassTestNativeKind(id value, NSString *name) {
    Class cls=NSClassFromString(name); return cls && [value isKindOfClass:cls];
}
static NSString *AxsHomeBackdropGlassTestNativeName(id value) {
    return value ? NSStringFromClass(object_getClass(value)) : @"";
}
static BOOL AxsHomeBackdropGlassTestNativeOwn(id value) {
    return [AxsHomeBackdropGlassTestNativeName(value) hasPrefix:@"AxsHomeBackdropGlassTest"];
}
static AxsHomeBackdropGlassTestNativeRoute AxsHomeBackdropGlassTestNativeRouteFor(UIView *host) {
    if (!host.window || AxsHomeBackdropGlassTestNativeOwn(host)) return AxsHomeBackdropGlassTestNativeNone;
    BOOL material=AxsHomeBackdropGlassTestNativeKind(host,@"MTMaterialView");
    BOOL effect=!material && AxsHomeBackdropGlassTestNativeKind(host,@"UIVisualEffectView");
    if (!effect && !material) return AxsHomeBackdropGlassTestNativeNone;
    BOOL notice=NO,dock=NO,search=NO;
    UIView *quickButton=nil;
    UIView *cursor=host.superview;
    for (NSUInteger depth=0; cursor && depth<16; ++depth,cursor=cursor.superview) {
        NSString *name=AxsHomeBackdropGlassTestNativeName(cursor);
        if ([name isEqualToString:@"SBSwitcherAppSuggestionBannerView"] ||
            [name containsString:@"StackViewBackground"] ||
            AxsHomeBackdropGlassTestNativeOwn(cursor)) return AxsHomeBackdropGlassTestNativeNone;
        if (material && AxsHomeBackdropGlassTestNativeKind(cursor,@"MTMaterialView"))
            return AxsHomeBackdropGlassTestNativeNone;
        if (effect && AxsHomeBackdropGlassTestNativeKind(cursor,@"UIVisualEffectView"))
            return AxsHomeBackdropGlassTestNativeNone;
        dock |= AxsHomeBackdropGlassTestNativeKind(cursor,@"SBDockView") ||
            AxsHomeBackdropGlassTestNativeKind(cursor,@"SBFloatingDockPlatterView");
        if (AxsHomeBackdropGlassTestNativeKind(cursor,@"CSQuickActionsButton")) quickButton=cursor;
        if (depth<8) search |= AxsHomeBackdropGlassTestNativeKind(cursor,@"SBFolderScrollAccessoryView");
        /* Main original 0x9a2c: notification ancestry, not a generic name substring. */
        if (depth<8) notice |= AxsHomeBackdropGlassTestNativeKind(cursor,@"NCNotificationShortLookView") ||
            AxsHomeBackdropGlassTestNativeKind(cursor,@"NCNotificationListView");
    }
    if (effect) {
        id container=nil;
        @try { container=[quickButton valueForKey:@"_containerView"]; }
        @catch (__unused NSException *e) { return AxsHomeBackdropGlassTestNativeNone; }
        return [container isKindOfClass:UIView.class] && host!=container &&
            [host isDescendantOfView:container] ? AxsHomeBackdropGlassTestNativeQuick : AxsHomeBackdropGlassTestNativeNone;
    }
    if (dock) return AxsHomeBackdropGlassTestNativeDock;
    if (search && [AxsHomeBackdropGlassTestNativeName(host) isEqualToString:@"MTMaterialView"])
        return AxsHomeBackdropGlassTestNativeSearch;
    return notice ? AxsHomeBackdropGlassTestNativeNotification : AxsHomeBackdropGlassTestNativeNone;
}
static BOOL AxsHomeBackdropGlassTestNativeEnabled(AxsHomeBackdropGlassTestNativeRoute r,
                                                 AxsHomeBackdropGlassTestSettings s) {
    if (!s.enabled) return NO;
    switch(r) {
        case AxsHomeBackdropGlassTestNativeDock: return s.dockEnabled;
        case AxsHomeBackdropGlassTestNativeNotification: return s.bannerEnabled;
        case AxsHomeBackdropGlassTestNativeQuick: return s.quickActionsEnabled;
        case AxsHomeBackdropGlassTestNativeSearch: return s.searchPillEnabled;
        default: return NO;
    }
}
static BOOL AxsHomeBackdropGlassTestNativeRead(id target,NSString *key,id *value) {
    if (!target) return NO;
    @try { *value=[target valueForKey:key]; return YES; }
    @catch (__unused NSException *e) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestNativeWrite(id target,NSString *key,id value) {
    if (!target) return NO;
    @try { [target setValue:value forKey:key]; return YES; }
    @catch (__unused NSException *e) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestNativeEqual(id a,id b) { return a==b || [a isEqual:b]; }

@interface AxsHomeBackdropGlassTestNativeChange : NSObject
@property(nonatomic,weak) id target;
@property(nonatomic,copy) NSString *key;
@property(nonatomic,strong) id original;
@property(nonatomic,strong) id applied;
@property(nonatomic) BOOL installed;
@end
@implementation AxsHomeBackdropGlassTestNativeChange
@end
@interface AxsHomeBackdropGlassTestNativeAttachment : NSObject
@property(nonatomic,weak) UIView *host;
@property(nonatomic,weak) UIWindow *window;
@property(nonatomic,strong) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestNativeChange *> *changes;
@property(nonatomic) AxsHomeBackdropGlassTestNativeRoute route;
@end
@implementation AxsHomeBackdropGlassTestNativeAttachment
- (void)dealloc { [_glass.layer removeFromSuperlayer]; }
@end

static BOOL AxsHomeBackdropGlassTestNativePlan(AxsHomeBackdropGlassTestNativeAttachment *state,
                                              id target,NSString *key,id value) {
    if (!target) return YES;
    for (AxsHomeBackdropGlassTestNativeChange *r in state.changes)
        if (r.target==target && [r.key isEqualToString:key]) return YES;
    id old=nil;
    if (!AxsHomeBackdropGlassTestNativeRead(target,key,&old)) return NO;
    if (state.changes.count>=256) return NO;
    AxsHomeBackdropGlassTestNativeChange *r=[AxsHomeBackdropGlassTestNativeChange new];
    r.target=target; r.key=key; r.original=old; r.applied=value;
    [state.changes addObject:r]; return YES;
}
static BOOL AxsHomeBackdropGlassTestNativeRestore(AxsHomeBackdropGlassTestNativeAttachment *state) {
    BOOL complete=YES;
    for (AxsHomeBackdropGlassTestNativeChange *r in state.changes.reverseObjectEnumerator) {
        if (!r.installed) continue;
        id target=r.target,current=nil;
        if (!target) { r.installed=NO; continue; }
        if (!AxsHomeBackdropGlassTestNativeRead(target,r.key,&current)) { complete=NO; continue; }
        if (AxsHomeBackdropGlassTestNativeEqual(current,r.original)) { r.installed=NO; continue; }
        if (!AxsHomeBackdropGlassTestNativeEqual(current,r.applied)) { r.installed=NO; continue; }
        (void)AxsHomeBackdropGlassTestNativeWrite(target,r.key,r.original);
        id actual=nil;
        if (AxsHomeBackdropGlassTestNativeRead(target,r.key,&actual) &&
            AxsHomeBackdropGlassTestNativeEqual(actual,r.original)) r.installed=NO;
        else complete=NO;
    }
    return complete; // failed write/read retains the baseline for a later lifecycle retry
}
static BOOL AxsHomeBackdropGlassTestNativeApply(AxsHomeBackdropGlassTestNativeAttachment *state) {
    for (AxsHomeBackdropGlassTestNativeChange *r in state.changes) {
        id target=r.target,current=nil;
        if (!target || !AxsHomeBackdropGlassTestNativeRead(target,r.key,&current)) return NO;
        if (r.installed) {
            if (!AxsHomeBackdropGlassTestNativeEqual(current,r.applied)) return NO;
            continue;
        }
        /* Even an external write equal to applied cannot transfer ownership. */
        if (!AxsHomeBackdropGlassTestNativeEqual(current,r.original)) return NO;
        if (AxsHomeBackdropGlassTestNativeEqual(current,r.applied)) continue;
        r.installed=YES;
        if (!AxsHomeBackdropGlassTestNativeWrite(target,r.key,r.applied)) return NO;
        id actual=nil;
        if (!AxsHomeBackdropGlassTestNativeRead(target,r.key,&actual) ||
            !AxsHomeBackdropGlassTestNativeEqual(actual,r.applied)) return NO;
    }
    for (AxsHomeBackdropGlassTestNativeChange *r in state.changes) {
        id current=nil;
        if (!r.target || !AxsHomeBackdropGlassTestNativeRead(r.target,r.key,&current) ||
            !AxsHomeBackdropGlassTestNativeEqual(current,r.applied)) return NO;
    }
    return YES;
}

/* Deliberately narrower than original a9bc: never walk foreground/content branches. */
static BOOL AxsHomeBackdropGlassTestNativeProtected(UIView *v) {
    NSString *n=AxsHomeBackdropGlassTestNativeName(v);
    return [v isKindOfClass:UILabel.class] || [v isKindOfClass:UIImageView.class] ||
        [v isKindOfClass:UIControl.class] || [v isKindOfClass:UITextView.class] ||
        [n containsString:@"ContentView"] || [n containsString:@"Vibrancy"] ||
        [n containsString:@"Glyph"] || AxsHomeBackdropGlassTestNativeOwn(v);
}
static BOOL AxsHomeBackdropGlassTestNativeOptionalPlan(AxsHomeBackdropGlassTestNativeAttachment *s,
                                                       id target,NSString *key,id value) {
    id ignored=nil;
    return !AxsHomeBackdropGlassTestNativeRead(target,key,&ignored) ||
        AxsHomeBackdropGlassTestNativePlan(s,target,key,value);
}
static BOOL AxsHomeBackdropGlassTestNativeLayerPlan(AxsHomeBackdropGlassTestNativeAttachment *s,
                                                    CALayer *layer,NSUInteger depth,NSUInteger *budget,
                                                    NSSet<CALayer *> *protected,NSUInteger *backgrounds) {
    if (!layer || !*budget || [protected containsObject:layer] || (layer==s.glass.layer || AxsHomeBackdropGlassTestNativeOwn(layer.delegate))) return YES;
    --*budget;
    NSString *n=AxsHomeBackdropGlassTestNativeName(layer);
    BOOL backdrop=AxsHomeBackdropGlassTestNativeKind(layer,@"CABackdropLayer") ||
        [n isEqualToString:@"_UIBackdropLayer"];
    BOOL backdropView=[AxsHomeBackdropGlassTestNativeName(layer.delegate) isEqualToString:@"_UIVisualEffectBackdropView"];
    if ((backdrop || backdropView) && layer!=s.host.layer) {
        if (!AxsHomeBackdropGlassTestNativePlan(s,layer,@"hidden",@YES) ||
            !AxsHomeBackdropGlassTestNativePlan(s,layer,@"opacity",@0.0)) return NO;
        ++*backgrounds;
    }
    if (backdrop || layer==s.host.layer) {
        if (!AxsHomeBackdropGlassTestNativePlan(s,layer,@"backgroundColor",nil)) return NO;
    }
    if (backdrop) {
        for (NSString *key in @[@"filters",@"backgroundFilters",@"compositingFilter"])
            if (!AxsHomeBackdropGlassTestNativeOptionalPlan(s,layer,key,nil)) return NO;
        if (backdrop && layer==s.host.layer) ++*backgrounds;
    }
    if (depth) for (CALayer *child in layer.sublayers.copy)
        if (!AxsHomeBackdropGlassTestNativeLayerPlan(s,child,depth-1,budget,protected,backgrounds)) return NO;
    return YES;
}
static BOOL AxsHomeBackdropGlassTestNativeProtectTree(UIView *view,NSMutableSet<CALayer *> *layers,
                                                       NSUInteger depth,NSUInteger *budget) {
    if (!*budget) return NO;
    --*budget;
    if (AxsHomeBackdropGlassTestNativeProtected(view)) { [layers addObject:view.layer]; return YES; }
    if (!depth) return view.subviews.count==0;
    for (UIView *child in view.subviews.copy)
        if (!AxsHomeBackdropGlassTestNativeProtectTree(child,layers,depth-1,budget)) return NO;
    return YES;
}
static BOOL AxsHomeBackdropGlassTestNativeBuildPlan(AxsHomeBackdropGlassTestNativeAttachment *s) {
    UIView *host=s.host;
    NSMutableSet<CALayer *> *protected=[NSMutableSet set];
    NSUInteger budget=256;
    for (UIView *child in host.subviews.copy)
        if (!AxsHomeBackdropGlassTestNativeProtectTree(child,protected,6,&budget)) return NO;
    /* A protected descendant also protects every intervening layer, not just its
       own UIView backing layer. A mixed background/foreground branch is untouched. */
    for (CALayer *leaf in protected.allObjects)
        for (CALayer *layer=leaf.superlayer;layer && layer!=host.layer;layer=layer.superlayer)
            [protected addObject:layer];
    if (protected.count && AxsHomeBackdropGlassTestNativeKind(host.layer,@"CABackdropLayer")) return NO;
    NSUInteger backgrounds=0; budget=256;
    if (!AxsHomeBackdropGlassTestNativeLayerPlan(s,host.layer,6,&budget,protected,&backgrounds) ||
        !budget || !backgrounds) return NO;
    /* Do not set UIVisualEffectView.effect=nil: it can recreate the content/glyph tree. */
    /* Only the backing layer color is changed; changing UIView.backgroundColor as well
       would invalidate its paired layer snapshot via UIKit setter side effects. */
    return AxsHomeBackdropGlassTestNativePlan(s,host,@"opaque",@NO);
}
static BOOL AxsHomeBackdropGlassTestNativeOwned(AxsHomeBackdropGlassTestNativeAttachment *s) {
    for (AxsHomeBackdropGlassTestNativeChange *r in s.changes) {
        id current=nil;
        if (!r.target || !AxsHomeBackdropGlassTestNativeRead(r.target,r.key,&current) ||
            !AxsHomeBackdropGlassTestNativeEqual(current,r.applied)) return NO;
    }
    return YES;
}
static BOOL AxsHomeBackdropGlassTestNativePlanMatches(AxsHomeBackdropGlassTestNativeAttachment *s) {
    AxsHomeBackdropGlassTestNativeAttachment *probe=[AxsHomeBackdropGlassTestNativeAttachment new];
    probe.host=s.host; probe.changes=[NSMutableArray array];
    /* No glass owner on probe: its dealloc must not detach the live layer. */
    if (!AxsHomeBackdropGlassTestNativeBuildPlan(probe) || probe.changes.count!=s.changes.count) return NO;
    for (AxsHomeBackdropGlassTestNativeChange *expected in probe.changes) {
        BOOL matched=NO;
        for (AxsHomeBackdropGlassTestNativeChange *prior in s.changes)
            if (expected.target==prior.target && [expected.key isEqual:prior.key] &&
                AxsHomeBackdropGlassTestNativeEqual(expected.applied,prior.applied)) { matched=YES; break; }
        if (!matched) return NO;
    }
    return YES;
}
static CGFloat AxsHomeBackdropGlassTestNativeRadius(UIView *host,AxsHomeBackdropGlassTestNativeRoute route) {
    CGFloat radius=host.layer.cornerRadius;
    if (!(radius>0.0) && route==AxsHomeBackdropGlassTestNativeDock) {
        for (UIView *p=host.superview;p;p=p.superview) {
            if (AxsHomeBackdropGlassTestNativeKind(p,@"SBDockView") ||
                AxsHomeBackdropGlassTestNativeKind(p,@"SBFloatingDockPlatterView")) {
                id value=nil;
                if (AxsHomeBackdropGlassTestNativeRead(p,@"dockCornerRadius",&value) &&
                    [value respondsToSelector:@selector(doubleValue)]) radius=[value doubleValue];
                if (!(radius>0.0)) radius=p.layer.cornerRadius;
                break;
            }
        }
    }
    if (!(radius>0.0)) radius=(route==AxsHomeBackdropGlassTestNativeQuick ||
        route==AxsHomeBackdropGlassTestNativeSearch) ? MIN(host.bounds.size.width,host.bounds.size.height)/2.0 : 13.0;
    return isfinite(radius) ? fmin(radius,MIN(host.bounds.size.width,host.bounds.size.height)/2.0) : 0;
}
static NSDictionary *AxsHomeBackdropGlassTestNativeAnimationToken(CAAnimation *a) {
    NSMutableDictionary *d=[NSMutableDictionary dictionary];
    for (NSString *key in @[@"beginTime",@"duration",@"speed",@"timeOffset",@"repeatCount",@"repeatDuration",
                            @"autoreverses",@"fillMode",@"removedOnCompletion",@"additive",@"cumulative",@"rotationMode",@"path",
                            @"timingFunction",@"keyPath",@"fromValue",@"toValue",@"byValue",
                            @"values",@"keyTimes",@"calculationMode",@"mass",@"stiffness",@"damping",@"initialVelocity"]) {
        id value=nil;
        if (AxsHomeBackdropGlassTestNativeRead(a,key,&value) && value) d[key]=value;
    }
    return d;
}
static void AxsHomeBackdropGlassTestNativeSyncCorners(CALayer *source,CALayer *dest) {
    NSString *prefix=@"AxsHomeBackdropGlassTestNative.cornerRadius.";
    NSMutableSet<NSString *> *wanted=[NSMutableSet set];
    NSMutableDictionary *tokens=objc_getAssociatedObject(dest,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey);
    if (![tokens isKindOfClass:NSMutableDictionary.class]) tokens=[NSMutableDictionary dictionary];
    objc_setAssociatedObject(dest,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey,tokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSString *key in source.animationKeys) {
        CAAnimation *a=[source animationForKey:key];
        BOOL radius=[a isKindOfClass:CAPropertyAnimation.class] &&
            [((CAPropertyAnimation *)a).keyPath isEqualToString:@"cornerRadius"];
        if (!radius || !a) continue;
        NSString *own=[prefix stringByAppendingString:key]; [wanted addObject:own];
        NSDictionary *token=AxsHomeBackdropGlassTestNativeAnimationToken(a);
        CAAnimation *previous=[dest animationForKey:own];
        NSDictionary *previousToken=tokens[own];
        if (previous && [token isEqual:previousToken]) continue;
        CAAnimation *copy=[a copy]; copy.delegate=nil;
        if (a.beginTime!=0) copy.beginTime=[dest convertTime:a.beginTime fromLayer:source];
        [dest addAnimation:copy forKey:own]; tokens[own]=token;
    }
    for (NSString *key in dest.animationKeys) if ([key hasPrefix:prefix] && ![wanted containsObject:key]) {
        [dest removeAnimationForKey:key]; [tokens removeObjectForKey:key];
    }
}

static void AxsHomeBackdropGlassTestNativeRemove(UIView *host) {
    AxsHomeBackdropGlassTestNativeAttachment *s=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey);
    if (!s) return;
    BOOL complete=NO;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        [s.glass.layer removeFromSuperlayer];
        complete=AxsHomeBackdropGlassTestNativeRestore(s);
    } @finally { [CATransaction commit]; }
    if (complete) objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    /* On failed restoration retain this state; detached-layer check retries and yields. */
}
void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *host) {
    if (!host) return;
    if (!NSThread.isMainThread) { __weak UIView *weak=host;
        dispatch_async(dispatch_get_main_queue(),^{ if (weak) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(weak); }); return; }
    if ([objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey) boolValue]) return;
    objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try { AxsHomeBackdropGlassTestNativeRemove(host); }
    @finally { objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *host) {
    if (!host) return;
    if (!NSThread.isMainThread) { __weak UIView *weak=host;
        dispatch_async(dispatch_get_main_queue(),^{ if (weak) AxsHomeBackdropGlassTestReconcileDockMaterial(weak); }); return; }
    if ([objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey) boolValue]) return;
    objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        AxsHomeBackdropGlassTestNativeRoute route=AxsHomeBackdropGlassTestNativeRouteFor(host);
        if (!AxsHomeBackdropGlassTestNativeHosts) AxsHomeBackdropGlassTestNativeHosts=[NSHashTable weakObjectsHashTable];
        if (route!=AxsHomeBackdropGlassTestNativeNone) [AxsHomeBackdropGlassTestNativeHosts addObject:host];
        CGRect b=host.bounds;
        AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
        if (!AxsHomeBackdropGlassTestNativeEnabled(route,settings) || host.hidden || host.alpha<=0 ||
            !isfinite(b.origin.x) || !isfinite(b.origin.y) || !isfinite(b.size.width) || !isfinite(b.size.height) ||
            b.size.width<=1 || b.size.height<=1 || b.size.width>4096 || b.size.height>4096) {
            AxsHomeBackdropGlassTestNativeRemove(host); return;
        }
        AxsHomeBackdropGlassTestNativeAttachment *s=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey);
        if (s && (s.route!=route || s.window!=host.window || s.glass.layer.superlayer!=host.layer ||
                  !AxsHomeBackdropGlassTestNativeOwned(s))) {
            /* Native/external ownership change: restore only ours and yield this event. */
            AxsHomeBackdropGlassTestNativeRemove(host); return;
        }
        BOOL fresh=!s;
        if (!s) {
            s=[AxsHomeBackdropGlassTestNativeAttachment new]; s.host=host; s.window=host.window; s.route=route;
            s.changes=[NSMutableArray array];
            s.glass=[AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:b];
            if (!s.glass) return;
            s.glass.userInteractionEnabled=NO;
            objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        AxsHomeBackdropGlassTestNativeView *glass=s.glass;
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        @try {
            glass.frame=b;
            glass.contentScaleFactor=host.window.screen.scale;
            glass.layer.contentsScale=host.window.screen.scale;
            glass.overrideUserInterfaceStyle=host.traitCollection.userInterfaceStyle;
            glass.layer.cornerRadius=AxsHomeBackdropGlassTestNativeRadius(host,route);
            glass.layer.cornerCurve=host.layer.cornerCurve;
            glass.layer.maskedCorners=host.layer.maskedCorners;
            glass.clipsToBounds=YES;
            CGFloat edge=1.0+22.0*settings.refractionThickness;
            CGFloat strength=40.0*settings.dispersion;
            BOOL newer=[NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion){17,0,0}];
            CGFloat blur=(newer?4.0:12.0)*settings.blur;
            NSNumber *h=@(edge), *r=@(strength), *blurValue=@(blur);
            if (![glass.refractionHeightOverride isEqual:h]) glass.refractionHeightOverride=h;
            if (![glass.refractionStrengthOverride isEqual:r]) glass.refractionStrengthOverride=r;
            if (![glass.blurRadiusOverride isEqual:blurValue]) glass.blurRadiusOverride=blurValue;
            if (glass.layer.superlayer!=host.layer || host.layer.sublayers.firstObject!=glass.layer) {
                [glass.layer removeFromSuperlayer]; [host.layer insertSublayer:glass.layer atIndex:0];
            }
            AxsHomeBackdropGlassTestNativeSyncCorners(host.layer,glass.layer);
            [glass axs_homeBackdropUpdateForHost:glass style:1];
            if (![glass axs_homeBackdropNativeReady] ||
                !(fresh ? AxsHomeBackdropGlassTestNativeBuildPlan(s) : AxsHomeBackdropGlassTestNativePlanMatches(s)) ||
                !AxsHomeBackdropGlassTestNativeApply(s)) {
                AxsHomeBackdropGlassTestNativeRemove(host); return;
            }
        } @catch (__unused NSException *e) { AxsHomeBackdropGlassTestNativeRemove(host); }
        @finally { [CATransaction commit]; }
    } @catch (__unused NSException *e) { AxsHomeBackdropGlassTestNativeRemove(host); }
    @finally { objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
static void AxsHomeBackdropGlassTestNativeScan(UIView *v,NSUInteger *budget,NSUInteger *count) {
    if (!v || !*budget || AxsHomeBackdropGlassTestNativeOwn(v)) return;
    --*budget;
    if (AxsHomeBackdropGlassTestNativeKind(v,@"MTMaterialView") ||
        AxsHomeBackdropGlassTestNativeKind(v,@"UIVisualEffectView")) {
        if (AxsHomeBackdropGlassTestNativeRouteFor(v)!=AxsHomeBackdropGlassTestNativeNone) ++*count;
        AxsHomeBackdropGlassTestReconcileDockMaterial(v);
    }
    for (UIView *child in v.subviews.copy) {
        if (!*budget) break;
        AxsHomeBackdropGlassTestNativeScan(child,budget,count);
    }
}
void AxsHomeBackdropGlassTestReconcileSubtree(UIView *root,NSUInteger budget) {
    if (!NSThread.isMainThread || !root) return;
    NSUInteger count=0; budget=MIN(budget,256);
    AxsHomeBackdropGlassTestNativeScan(root,&budget,&count);
}
NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class ignoredClass) {
    (void)ignoredClass;
    if (!NSThread.isMainThread) return 0;
    NSUInteger budget=3000,count=0;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
            AxsHomeBackdropGlassTestNativeScan(window,&budget,&count);
            if (!budget) return count;
        }
    }
    return count;
}
void AxsHomeBackdropGlassTestRefreshAllHosts(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestRefreshAllHosts();}); return; }
    for (UIView *host in AxsHomeBackdropGlassTestNativeHosts.allObjects) {
        AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);
        AxsHomeBackdropGlassTestReconcileDockMaterial(host);
    }
    (void)AxsHomeBackdropGlassTestScanDockMaterials(objc_getClass("MTMaterialView") ?: UIView.class);
}
