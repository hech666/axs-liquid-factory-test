#import "AxsHomeBackdropGlassTestRh15Volume.h"
#import "../../Headers/AxsHomeBackdropGlassTestPreferences.h"
#import "../Native/AxsHomeBackdropGlassTestNativeView.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

/* Narrow adaptation of Liquidify 1db08/1ec20/1f224/2178c. The material is
 * the source SIBLING, never a screenshot source or the full slider root.
 * Only a foreground-free material implementation may be suppressed. */
static char AxsHomeBackdropGlassTestRh15VolumeStateKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestRh15VolumeSliders;
static BOOL AxsHomeBackdropGlassTestRh15VolumeInstalled, AxsHomeBackdropGlassTestRh15VolumeBusy;
static NSDictionary *AxsHomeBackdropGlassTestRh15VolumeNumbers;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeEvents, AxsHomeBackdropGlassTestRh15VolumeMatches;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeReadyEvents, AxsHomeBackdropGlassTestRh15VolumeFailures;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeRestores;
static NSMutableDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestRh15VolumeFailureReasons;
static NSString *AxsHomeBackdropGlassTestRh15VolumeLastFailure;
static NSString * const AxsHomeBackdropGlassTestRh15VolumeAnimationPrefix=@"AxsHomeBackdropGlassTestRh15Volume.animation.";

@class AxsHomeBackdropGlassTestRh15VolumeLayerJournal;
@interface AxsHomeBackdropGlassTestRh15VolumeAttachment : NSObject
@property(nonatomic,weak) UIView *slider;
@property(nonatomic,weak) UIView *wrapper;
@property(nonatomic,weak) UIView *source;
@property(nonatomic,weak) UIView *hudRoot;
@property(nonatomic,strong) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic,strong) NSMutableDictionary<NSString *,CAAnimation *> *animationTokens;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestRh15VolumeLayerJournal *> *journals;
@property(nonatomic) BOOL ready;
@property(nonatomic) BOOL attemptedRebuild;
- (BOOL)axs_homeBackdropRh15VolumeRestore;
@end

static BOOL AxsHomeBackdropGlassTestRh15VolumeIs(UIView *view,NSString *name) {
    Class cls=NSClassFromString(name); return cls && [view isKindOfClass:cls];
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeOwn(UIView *view) {
    return [view isKindOfClass:AxsHomeBackdropGlassTestNativeView.class];
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeWrapper(UIView *view) {
    return AxsHomeBackdropGlassTestRh15VolumeIs(view,@"SBElasticSliderMaterialWrapperView") ||
        AxsHomeBackdropGlassTestRh15VolumeIs(view,@"_CCUIBaseSliderContentView");
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeContains(UIView *ancestor,UIView *child) {
    return ancestor && child && (ancestor==child || [child isDescendantOfView:ancestor]);
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeIdentity(UIView *view) {
    return [view.accessibilityIdentifier isEqualToString:@"sb-volume-hud"];
}
static void AxsHomeBackdropGlassTestRh15VolumeFail(NSString *reason) {
    ++AxsHomeBackdropGlassTestRh15VolumeFailures;
    AxsHomeBackdropGlassTestRh15VolumeLastFailure=reason;
    if (!AxsHomeBackdropGlassTestRh15VolumeFailureReasons)
        AxsHomeBackdropGlassTestRh15VolumeFailureReasons=[NSMutableDictionary dictionary];
    AxsHomeBackdropGlassTestRh15VolumeFailureReasons[reason]=@([AxsHomeBackdropGlassTestRh15VolumeFailureReasons[reason] unsignedIntegerValue]+1);
}
static void AxsHomeBackdropGlassTestRh15VolumeApplySettings(AxsHomeBackdropGlassTestSettings settings) {
    double t=isfinite(settings.refractionThickness)?fmin(1.0,fmax(0.0,settings.refractionThickness)):.5;
    double d=isfinite(settings.dispersion)?fmin(1.0,fmax(0.0,settings.dispersion)):.5;
    double b=isfinite(settings.blur)?fmin(1.0,fmax(0.0,settings.blur)):.5;
    BOOL newer=[NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion){17,0,0}];
    AxsHomeBackdropGlassTestRh15VolumeNumbers=@{@"blurRadius":@((newer?4.0:12.0)*b),
        @"refractionStrength":@(40.0*d),@"refractionEdgeDistance":@(1.0+22.0*t),
        @"refractionOuterEdgeDistance":@2.0,@"meshCornerResolution":@12.0};
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeEnabled(void) {
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    return AxsHomeBackdropGlassTestRh15VolumeInstalled && settings.enabled && settings.volumeHUDEnabled;
}
/* The recovery pipeline identifies exact MTMaterialView objects and then uses
 * root/parent geometry to distinguish them. Do not reject a material because
 * this OS adds backdrop/tint implementation children or layer contents. */
static BOOL AxsHomeBackdropGlassTestRh15VolumePureSource(UIView *source) {
    return AxsHomeBackdropGlassTestRh15VolumeIs(source,@"MTMaterialView");
}
/* Material callbacks are the primary entry (original 1e474). Root and wrapper
 * are resolved UPWARD from the material, not by assuming a wrapper above slider. */
static UIView *AxsHomeBackdropGlassTestRh15VolumeWrapperForSlider(UIView *slider) {
    for (UIView *p=slider.superview;p && p!=slider.window;p=p.superview)
        if (AxsHomeBackdropGlassTestRh15VolumeWrapper(p)) return p;
    NSMutableArray<UIView *> *queue=[NSMutableArray arrayWithObject:slider];
    UIView *match=nil;
    for (NSUInteger i=0;i<queue.count && i<256;++i) {
        UIView *candidate=queue[i];
        if (candidate!=slider && AxsHomeBackdropGlassTestRh15VolumeWrapper(candidate)) {
            BOOL hasMaterial=NO;
            for (UIView *child in candidate.subviews) if (AxsHomeBackdropGlassTestRh15VolumeIs(child,@"MTMaterialView")) { hasMaterial=YES; break; }
            if (hasMaterial) { if (match) return nil; match=candidate; continue; }
        }
        if (AxsHomeBackdropGlassTestRh15VolumeOwn(candidate)) continue;
        for (UIView *child in candidate.subviews.copy) { if (queue.count>=256) break; [queue addObject:child]; }
    }
    return match;
}
static UIView *AxsHomeBackdropGlassTestRh15VolumeWrapperForMaterial(UIView *material) {
    for (UIView *p=material.superview;p;p=p.superview)
        if (AxsHomeBackdropGlassTestRh15VolumeWrapper(p)) return p;
    return nil;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeOriginalRootCandidate(UIView *view,NSUInteger depth,NSUInteger *budget) {
    if (!view || !depth || !budget || !*budget || AxsHomeBackdropGlassTestRh15VolumeOwn(view)) return NO;
    --*budget;
    if (AxsHomeBackdropGlassTestRh15VolumeIs(view,@"SBElasticSliderView") ||
        AxsHomeBackdropGlassTestRh15VolumeIs(view,@"SBElasticVolumeSliderView") ||
        AxsHomeBackdropGlassTestRh15VolumeIdentity(view)) return YES;
    for (UIView *child in view.subviews.copy)
        if (AxsHomeBackdropGlassTestRh15VolumeOriginalRootCandidate(child,depth-1,budget)) return YES;
    return NO;
}
static UIView *AxsHomeBackdropGlassTestRh15VolumeSelect(UIView *slider,UIView **selectedWrapper,UIView **selectedHUDRoot,NSString **reason) {
    UIView *wrapper=AxsHomeBackdropGlassTestRh15VolumeWrapperForSlider(slider);
    if (!wrapper || !AxsHomeBackdropGlassTestRh15VolumeContains(wrapper,slider)) {
        *reason=@"no-parent-material-wrapper"; return nil;
    }
    NSMutableArray<UIView *> *children=[NSMutableArray array];
    for (UIView *child in wrapper.subviews.copy)
        if (!AxsHomeBackdropGlassTestRh15VolumeOwn(child)) [children addObject:child];
    NSMutableArray<UIView *> *candidates=[NSMutableArray array];
    NSMutableArray<NSArray<UIView *> *> *identified=[NSMutableArray array];
    for (NSUInteger i=0;i<children.count;++i) {
        UIView *material=children[i];
        if (!AxsHomeBackdropGlassTestRh15VolumeIs(material,@"MTMaterialView") ||
            AxsHomeBackdropGlassTestRh15VolumeWrapperForMaterial(material)!=wrapper) continue;
        [candidates addObject:material];
        // Original 1e474 uses the material as entry, verifies its parent wrapper,
        // then pairs it with the immediately following HUD/root sibling. Existing
        // owned glass is excluded because original 21300 does the same.
        if (i+1<children.count) {
            UIView *root=children[i+1];
            if (!AxsHomeBackdropGlassTestRh15VolumeOwn(root)) {
                NSUInteger budget=256;
                if (AxsHomeBackdropGlassTestRh15VolumeOriginalRootCandidate(root,12,&budget))
                    [identified addObject:@[material,root]];
            }
        }
    }
    UIView *source=nil,*hudRoot=nil;
    if (identified.count==1) { source=identified.firstObject[0]; hudRoot=identified.firstObject[1]; }
    else if (identified.count>1) { *reason=@"ambiguous-adjacent-hud-roots"; return nil; }
    else if (AxsHomeBackdropGlassTestRh15VolumeContains(slider,wrapper) && candidates.count==1) {
        // The recovered route also reaches a material wrapper below its HUD root.
        source=candidates.firstObject; hudRoot=slider;
    } else if (AxsHomeBackdropGlassTestRh15VolumeIs(wrapper,@"_CCUIBaseSliderContentView") && candidates.count==1) {
        source=candidates.firstObject; hudRoot=slider; // Original CCUI path has separate geometry validation.
    } else if (candidates.count>1) { *reason=@"ambiguous-wrapper-materials"; return nil; }
    else if (candidates.count==1) { *reason=@"no-adjacent-hud-root"; return nil; }
    if (!source || !hudRoot) { *reason=@"no-wrapper-material-or-root"; return nil; }
    if (selectedWrapper) *selectedWrapper=wrapper;
    if (selectedHUDRoot) *selectedHUDRoot=hudRoot;
    return source;
}

@interface AxsHomeBackdropGlassTestRh15VolumeLayerJournal : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic) BOOL originalViewHidden, ownsViewHidden;
@end
@implementation AxsHomeBackdropGlassTestRh15VolumeLayerJournal @end
static AxsHomeBackdropGlassTestRh15VolumeLayerJournal *AxsHomeBackdropGlassTestRh15VolumeJournalForView(
    AxsHomeBackdropGlassTestRh15VolumeAttachment *state,UIView *view,BOOL create) {
    for (AxsHomeBackdropGlassTestRh15VolumeLayerJournal *entry in state.journals)
        if (entry.view==view) return entry;
    if (!create) return nil;
    AxsHomeBackdropGlassTestRh15VolumeLayerJournal *entry=[AxsHomeBackdropGlassTestRh15VolumeLayerJournal new];
    entry.view=view; entry.originalViewHidden=view.hidden; [state.journals addObject:entry];
    return entry;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeOwnsHiddenMaterial(UIView *view) {
    for (UIView *slider in AxsHomeBackdropGlassTestRh15VolumeSliders.allObjects) {
        AxsHomeBackdropGlassTestRh15VolumeAttachment *state=objc_getAssociatedObject(slider,&AxsHomeBackdropGlassTestRh15VolumeStateKey);
        for (AxsHomeBackdropGlassTestRh15VolumeLayerJournal *entry in state.journals)
            if (entry.view==view && entry.ownsViewHidden) return YES;
    }
    return NO;
}
@implementation AxsHomeBackdropGlassTestRh15VolumeAttachment
- (void)dealloc {
    NSArray<AxsHomeBackdropGlassTestRh15VolumeLayerJournal *> *journal=[_journals copy];
    AxsHomeBackdropGlassTestNativeView *glass=_glass;
    void (^cleanup)(void)=^{
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        @try {
            for (AxsHomeBackdropGlassTestRh15VolumeLayerJournal *j in journal.reverseObjectEnumerator) {
                if (j.ownsViewHidden && j.view.hidden) {
                    j.ownsViewHidden=NO;
                    j.view.hidden=j.originalViewHidden;
                }
            }
            [glass removeFromSuperview];
        } @catch (__unused NSException *e) {} @finally { [CATransaction commit]; }
    };
    if (NSThread.isMainThread) cleanup(); else dispatch_async(dispatch_get_main_queue(),cleanup);
}
- (BOOL)axs_homeBackdropRh15VolumeRestore {
    BOOL complete=YES;
    for (AxsHomeBackdropGlassTestRh15VolumeLayerJournal *j in self.journals.reverseObjectEnumerator) {
        UIView *view=j.view;
        @try {
            if (j.ownsViewHidden) {
                j.ownsViewHidden=NO; // Permit our own UIView setter to restore the baseline.
                if (view && view.hidden) {
                    view.hidden=j.originalViewHidden;
                    if (view.hidden!=j.originalViewHidden) { j.ownsViewHidden=YES; complete=NO; continue; }
                }
            }
        } @catch (__unused NSException *e) { complete=NO; }
    }
    if (complete && self.journals.count) {
        ++AxsHomeBackdropGlassTestRh15VolumeRestores;
        [self.journals removeAllObjects];
    }
    return complete;
}
@end

static void AxsHomeBackdropGlassTestRh15VolumeDrop(UIView *slider) {
    if (!slider) return;
    AxsHomeBackdropGlassTestRh15VolumeAttachment *s=objc_getAssociatedObject(slider,&AxsHomeBackdropGlassTestRh15VolumeStateKey);
    if (!s) return;
    s.ready=NO;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        [s.glass removeFromSuperview];
        BOOL restored=[s axs_homeBackdropRh15VolumeRestore];
        if (restored) objc_setAssociatedObject(slider,&AxsHomeBackdropGlassTestRh15VolumeStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        else AxsHomeBackdropGlassTestRh15VolumeFail(@"material-restore-pending");
    } @catch (__unused NSException *e) { AxsHomeBackdropGlassTestRh15VolumeFail(@"teardown-exception"); }
    @finally { [CATransaction commit]; }
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeFiniteRect(CGRect r) {
    return isfinite(r.origin.x)&&isfinite(r.origin.y)&&isfinite(r.size.width)&&isfinite(r.size.height)&&
        r.size.width>1.0&&r.size.height>1.0&&r.size.width<=1024.0&&r.size.height<=1024.0;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeCandidateMaterial(AxsHomeBackdropGlassTestRh15VolumeAttachment *s,UIView *view) {
    if (!view || view==s.source || !AxsHomeBackdropGlassTestRh15VolumePureSource(view)) return NO;
    UIView *parent=view.superview;
    if (!parent) return NO;
    CGSize candidate=view.bounds.size,reference=s.source.bounds.size;
    if (!isfinite(candidate.width) || !isfinite(candidate.height) ||
        fabs(candidate.width-reference.width)>1.0 || fabs(candidate.height-reference.height)>1.0) return NO;
    if (parent==s.wrapper || AxsHomeBackdropGlassTestRh15VolumeIs(parent,@"SBElasticSliderView") ||
        AxsHomeBackdropGlassTestRh15VolumeIs(parent,@"SBElasticVolumeSliderView")) return YES;
    CGSize p=parent.bounds.size;
    return parent.layer.masksToBounds && parent.layer.cornerRadius>0.0 &&
        isfinite(p.width) && isfinite(p.height) &&
        fabs(p.width-candidate.width)<=1.0 && fabs(p.height-candidate.height)<=1.0;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeSuppress(AxsHomeBackdropGlassTestRh15VolumeAttachment *s) {
    if (!AxsHomeBackdropGlassTestRh15VolumePureSource(s.source) || !s.wrapper || !s.hudRoot) return NO;
    NSMutableOrderedSet<UIView *> *roots=[NSMutableOrderedSet orderedSetWithObjects:s.wrapper,s.hudRoot,nil];
    NSMutableOrderedSet<UIView *> *candidates=[NSMutableOrderedSet orderedSet];
    NSUInteger budget=512;
    for (UIView *root in roots.array) {
        if (!root) continue;
        NSMutableArray<UIView *> *queue=[NSMutableArray arrayWithObject:root];
        NSUInteger cursor=0;
        while (cursor<queue.count && budget) {
            UIView *view=queue[cursor++]; --budget;
            if (AxsHomeBackdropGlassTestRh15VolumeOwn(view)) continue;
            if (AxsHomeBackdropGlassTestRh15VolumeIs(view,@"MTMaterialView") &&
                AxsHomeBackdropGlassTestRh15VolumeCandidateMaterial(s,view)) [candidates addObject:view];
            for (UIView *child in view.subviews.copy) { if (queue.count>=512) break; [queue addObject:child]; }
        }
        if (!budget) break;
    }
    @try {
        for (UIView *material in candidates) {
            AxsHomeBackdropGlassTestRh15VolumeLayerJournal *entry=AxsHomeBackdropGlassTestRh15VolumeJournalForView(s,material,YES);
            if (!entry.ownsViewHidden || !material.hidden) entry.originalViewHidden=material.hidden;
            entry.ownsViewHidden=YES;
            material.hidden=YES; // Original 0x224a4; never hide the root or its fill/icon.
            if (!material.hidden) return NO;
        }
        return YES;
    } @catch (__unused NSException *exception) { return NO; }
}
static CGRect AxsHomeBackdropGlassTestRh15VolumeFrame(UIView *root,UIView *parent) {
    return root && parent ? [parent convertRect:root.bounds fromView:root] : CGRectNull;
}
static void AxsHomeBackdropGlassTestRh15VolumeSyncAnimations(AxsHomeBackdropGlassTestRh15VolumeAttachment *s) {
    CALayer *from=s.hudRoot.layer,*to=s.glass.layer;
    NSMutableSet<NSString *> *wanted=[NSMutableSet set];
    for (NSString *key in from.animationKeys ?: @[]) {
        CAAnimation *animation=[from animationForKey:key];
        if (![animation isKindOfClass:CAPropertyAnimation.class]) continue;
        NSString *path=((CAPropertyAnimation *)animation).keyPath;
        if (![@[@"bounds",@"bounds.size",@"position",@"position.x",@"position.y",@"cornerRadius",@"opacity"] containsObject:path]) continue;
        NSString *target=[AxsHomeBackdropGlassTestRh15VolumeAnimationPrefix stringByAppendingString:key];
        [wanted addObject:target];
        if (s.animationTokens[key]==animation && [to animationForKey:target]) continue;
        CAAnimation *copy=[animation copy]; copy.delegate=nil;
        if (copy.beginTime!=0.0) copy.beginTime=[to convertTime:copy.beginTime fromLayer:from];
        [to addAnimation:copy forKey:target]; s.animationTokens[key]=animation;
    }
    for (NSString *key in to.animationKeys ?: @[]) if ([key hasPrefix:AxsHomeBackdropGlassTestRh15VolumeAnimationPrefix] && ![wanted containsObject:key]) {
        [to removeAnimationForKey:key]; [s.animationTokens removeObjectForKey:[key substringFromIndex:AxsHomeBackdropGlassTestRh15VolumeAnimationPrefix.length]];
    }
}
/* A ready attachment has already passed initial source identification. During
 * elastic show/settle, source and root model bounds need not advance together.
 * Keep that exact live tuple eligible; never extend this to a new material,
 * a changed wrapper/window, a detached glass or a failed native renderer. */
static BOOL AxsHomeBackdropGlassTestRh15VolumeEstablished(
        AxsHomeBackdropGlassTestRh15VolumeAttachment *s,UIView *source,
        UIView *wrapper,UIView *root,UIView *parent) {
    return s && s.ready && s.source==source && s.wrapper==wrapper && s.hudRoot==root &&
        source && root && parent && source.superview==parent && s.glass.superview==parent &&
        s.glass.layer.superlayer==parent.layer && s.glass.window!=nil &&
        s.glass.window==source.window && root.window==source.window && parent.window==source.window &&
        AxsHomeBackdropGlassTestRh15VolumeContains(wrapper,s.slider) &&
        AxsHomeBackdropGlassTestRh15VolumeContains(wrapper,source) &&
        AxsHomeBackdropGlassTestRh15VolumeWrapperForMaterial(source)==wrapper &&
        (root.superview==parent || AxsHomeBackdropGlassTestRh15VolumeContains(root,parent));
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeGeometry(UIView *source,UIView *root,UIView *parent,
        BOOL allowsOwnHidden,BOOL established) {
    CGRect f=AxsHomeBackdropGlassTestRh15VolumeFrame(root,parent);
    CGSize sourceSize=source.bounds.size, rootSize=root.bounds.size;
    /* 0x1fef0..0x1ff40 uses equal sizes to classify competing materials, not
     * as an every-refresh teardown condition for an established source/root.
     * Preserve strict initial selection while following the root's frame once
     * attached. Nonfinite, zero/huge, hidden and off-window cases still fail. */
    BOOL matchingSize=fabs(sourceSize.width-rootSize.width)<=1.0 &&
        fabs(sourceSize.height-rootSize.height)<=1.0;
    return source && root && parent && AxsHomeBackdropGlassTestRh15VolumeFiniteRect(f) &&
        AxsHomeBackdropGlassTestRh15VolumeFiniteRect(source.bounds) &&
        AxsHomeBackdropGlassTestRh15VolumeFiniteRect(root.bounds) &&
        isfinite(root.layer.cornerRadius) && isfinite(source.alpha) && isfinite(root.alpha) &&
        (established || matchingSize) &&
        (!source.hidden || allowsOwnHidden) && !root.hidden && source.window!=nil &&
        root.window==source.window && parent.window==source.window;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumePreserveInsertionOrder(UIView *source,UIView *root,UIView *parent,UIView *glass) {
    if (!source || !root || !parent || source.superview!=parent) return NO;
    if (root.superview==parent) {
        NSUInteger materialIndex=[parent.subviews indexOfObjectIdenticalTo:source];
        NSUInteger rootIndex=[parent.subviews indexOfObjectIdenticalTo:root];
        if (materialIndex==NSNotFound || rootIndex==NSNotFound || materialIndex>=rootIndex) return NO;
        if (glass && glass.superview==parent) {
            NSUInteger glassIndex=[parent.subviews indexOfObjectIdenticalTo:glass];
            if (glassIndex==NSNotFound || glassIndex<=materialIndex || glassIndex>=rootIndex)
                [parent insertSubview:glass aboveSubview:source];
        }
        NSUInteger glassIndex=glass && glass.superview==parent?[parent.subviews indexOfObjectIdenticalTo:glass]:NSNotFound;
        rootIndex=[parent.subviews indexOfObjectIdenticalTo:root];
        return glassIndex!=NSNotFound && materialIndex<glassIndex && glassIndex<rootIndex;
    }
    // When the recovered HUD root contains the material's parent, the glass is
    // inserted within that root's branch and cannot cover it as a sibling.
    return AxsHomeBackdropGlassTestRh15VolumeContains(root,parent);
}
static void AxsHomeBackdropGlassTestRh15VolumeReconcile(UIView *slider);
static void AxsHomeBackdropGlassTestRh15VolumeReconcileOne(UIView *slider) {
    ++AxsHomeBackdropGlassTestRh15VolumeEvents;
    if (!AxsHomeBackdropGlassTestRh15VolumeEnabled()) { AxsHomeBackdropGlassTestRh15VolumeDrop(slider); return; }
    if (!AxsHomeBackdropGlassTestRh15VolumeIs(slider,@"SBElasticVolumeSliderView")) return;
    if (!AxsHomeBackdropGlassTestRh15VolumeSliders) AxsHomeBackdropGlassTestRh15VolumeSliders=[NSHashTable weakObjectsHashTable];
    if (![AxsHomeBackdropGlassTestRh15VolumeSliders containsObject:slider]) {
        [AxsHomeBackdropGlassTestRh15VolumeSliders addObject:slider]; ++AxsHomeBackdropGlassTestRh15VolumeMatches;
    }
    AxsHomeBackdropGlassTestRh15VolumeAttachment *s=objc_getAssociatedObject(slider,&AxsHomeBackdropGlassTestRh15VolumeStateKey);
    if (!slider.window) { if (s) AxsHomeBackdropGlassTestRh15VolumeDrop(slider); return; }
    UIView *wrapper=nil,*hudRoot=nil;
    NSString *reason=nil;
    UIView *source=AxsHomeBackdropGlassTestRh15VolumeSelect(slider,&wrapper,&hudRoot,&reason);
    if (!source) {
        UIView *liveWrapper=AxsHomeBackdropGlassTestRh15VolumeWrapperForSlider(slider);
        AxsHomeBackdropGlassTestRh15VolumeLayerJournal *journal=s.journals.firstObject;
        BOOL ownHidden=s && journal.view==s.source && journal.ownsViewHidden;
        BOOL established=AxsHomeBackdropGlassTestRh15VolumeEstablished(s,s.source,s.wrapper,s.hudRoot,s.source.superview);
        BOOL retained=s && s.source && s.hudRoot && s.wrapper && liveWrapper==s.wrapper &&
            established && AxsHomeBackdropGlassTestRh15VolumeContains(s.wrapper,slider) &&
            AxsHomeBackdropGlassTestRh15VolumeContains(s.wrapper,s.source) &&
            AxsHomeBackdropGlassTestRh15VolumeWrapperForMaterial(s.source)==s.wrapper &&
            AxsHomeBackdropGlassTestRh15VolumeGeometry(s.source,s.hudRoot,s.source.superview,ownHidden,YES);
        if (retained) { source=s.source; wrapper=s.wrapper; hudRoot=s.hudRoot; }
        else { if (s) AxsHomeBackdropGlassTestRh15VolumeDrop(slider); return; }
    }
    if (!AxsHomeBackdropGlassTestRh15VolumePureSource(source)) {
        AxsHomeBackdropGlassTestRh15VolumeFail(@"unsafe-material-contents");
        if (s) AxsHomeBackdropGlassTestRh15VolumeDrop(slider); return;
    }
    UIView *parent=source.superview;
    AxsHomeBackdropGlassTestRh15VolumeLayerJournal *sourceJournal=s.journals.firstObject;
    BOOL allowOwnHidden=s && sourceJournal.view==source && sourceJournal.ownsViewHidden;
    BOOL establishedAttachment=AxsHomeBackdropGlassTestRh15VolumeEstablished(s,source,wrapper,hudRoot,parent);
    if (!parent || !AxsHomeBackdropGlassTestRh15VolumeGeometry(source,hudRoot,parent,allowOwnHidden,establishedAttachment)) {
        AxsHomeBackdropGlassTestRh15VolumeFail(@"invalid-source-geometry");
        if (s) AxsHomeBackdropGlassTestRh15VolumeDrop(slider); return;
    }
    if (s && (s.source!=source || s.wrapper!=wrapper || s.hudRoot!=hudRoot || s.glass.superview!=parent)) {
        AxsHomeBackdropGlassTestRh15VolumeDrop(slider);
        s=objc_getAssociatedObject(slider,&AxsHomeBackdropGlassTestRh15VolumeStateKey);
        if (s) return; // A failed rollback retains its original baseline.
    }
    if (!s) {
        CGRect frame=AxsHomeBackdropGlassTestRh15VolumeFrame(hudRoot,parent);
        AxsHomeBackdropGlassTestNativeView *glass=[AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:frame];
        if (!glass) { AxsHomeBackdropGlassTestRh15VolumeFail(@"renderer-create-failed"); return; }
        s=[AxsHomeBackdropGlassTestRh15VolumeAttachment new];
        s.slider=slider; s.wrapper=wrapper; s.source=source; s.hudRoot=hudRoot; s.glass=glass;
        s.journals=[NSMutableArray array]; s.animationTokens=[NSMutableDictionary dictionary];
        objc_setAssociatedObject(slider,&AxsHomeBackdropGlassTestRh15VolumeStateKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        glass.userInteractionEnabled=NO; glass.isAccessibilityElement=NO; glass.accessibilityElementsHidden=YES;
        glass.AxsHomeBackdropGlassTestNative_configurationNumbers=AxsHomeBackdropGlassTestRh15VolumeNumbers;
        [parent insertSubview:glass aboveSubview:source];
    }
    if (!AxsHomeBackdropGlassTestRh15VolumePreserveInsertionOrder(source,hudRoot,parent,s.glass)) {
        AxsHomeBackdropGlassTestRh15VolumeFail(@"material-glass-root-order");
        AxsHomeBackdropGlassTestRh15VolumeDrop(slider); return;
    }
    CGRect frame=AxsHomeBackdropGlassTestRh15VolumeFrame(hudRoot,parent);
    if (!CGRectEqualToRect(s.glass.frame,frame)) s.glass.frame=frame;
    if (![s.glass.AxsHomeBackdropGlassTestNative_configurationNumbers isEqualToDictionary:AxsHomeBackdropGlassTestRh15VolumeNumbers])
        s.glass.AxsHomeBackdropGlassTestNative_configurationNumbers=AxsHomeBackdropGlassTestRh15VolumeNumbers;
    CGSize rootSize=hudRoot.bounds.size;
    s.glass.layer.cornerRadius=MIN(rootSize.width,rootSize.height)*0.5;
    s.glass.layer.maskedCorners=hudRoot.layer.maskedCorners;
    s.glass.layer.cornerCurve=hudRoot.layer.cornerCurve ?: kCACornerCurveCircular;
    // The recovered 0x20444 call updates the glass with itself as host. Its live
    // backdrop is therefore rendered by the glass layer, not by the stock mat.
    [s.glass axs_homeBackdropUpdateForHost:s.glass style:1];
    BOOL nativeReady=s.glass.superview==parent && s.glass.layer.superlayer==parent.layer &&
        [s.glass axs_homeBackdropNativeReady];
    if (!nativeReady && !s.attemptedRebuild) {
        s.attemptedRebuild=YES;
        nativeReady=[s.glass axs_homeBackdropRebuildForHost:s.glass style:1] && [s.glass axs_homeBackdropNativeReady];
    }
    if (!nativeReady) {
        s.ready=NO; AxsHomeBackdropGlassTestRh15VolumeFail(@"native-not-ready");
        AxsHomeBackdropGlassTestRh15VolumeDrop(slider);
        return; // Failure restores the journal before returning to stock rendering.
    }
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    BOOL suppressed=NO;
    @try {
        suppressed=AxsHomeBackdropGlassTestRh15VolumeSuppress(s);
        if (!suppressed) {
            s.ready=NO;
            AxsHomeBackdropGlassTestRh15VolumeFail(@"stock-material-suppression-failed");
            AxsHomeBackdropGlassTestRh15VolumeDrop(slider);
            return;
        }
    } @catch (__unused NSException *e) {
        s.ready=NO;
        AxsHomeBackdropGlassTestRh15VolumeFail(@"attach-or-suppress-exception");
        AxsHomeBackdropGlassTestRh15VolumeDrop(slider); return;
    } @finally { [CATransaction commit]; }
    if (!s.ready) ++AxsHomeBackdropGlassTestRh15VolumeReadyEvents;
    s.ready=YES;
    [parent insertSubview:s.glass aboveSubview:source];
    AxsHomeBackdropGlassTestRh15VolumeSyncAnimations(s);
}
static void AxsHomeBackdropGlassTestRh15VolumeReconcileObject(id object) {
    if (![object isKindOfClass:UIView.class]) return;
    UIView *view=object;
    if (AxsHomeBackdropGlassTestRh15VolumeIs(view,@"SBElasticVolumeSliderView")) {
        AxsHomeBackdropGlassTestRh15VolumeReconcile(view); return;
    }
    for (UIView *p=view;p && p!=view.window;p=p.superview) {
        if (AxsHomeBackdropGlassTestRh15VolumeIs(p,@"SBElasticVolumeSliderView")) {
            AxsHomeBackdropGlassTestRh15VolumeReconcile(p); return;
        }
    }
    UIView *wrapper=nil;
    for (UIView *p=view;p;p=p.superview) {
        if (AxsHomeBackdropGlassTestRh15VolumeWrapper(p)) { wrapper=p; break; }
    }
    if (!wrapper) return;
    // MTMaterialView is a direct sibling of the HUD/root, not its ancestor;
    // walk that wrapper branch so material layout callbacks refresh the pair.
    NSMutableArray<UIView *> *queue=[NSMutableArray arrayWithObject:wrapper];
    for (NSUInteger i=0;i<queue.count && i<256;++i) {
        UIView *candidate=queue[i];
        if (AxsHomeBackdropGlassTestRh15VolumeIs(candidate,@"SBElasticVolumeSliderView"))
            AxsHomeBackdropGlassTestRh15VolumeReconcile(candidate);
        if (AxsHomeBackdropGlassTestRh15VolumeOwn(candidate)) continue;
        for (UIView *child in candidate.subviews.copy) { if (queue.count>=256) break; [queue addObject:child]; }
    }
}
static void AxsHomeBackdropGlassTestRh15VolumeReconcile(UIView *slider) {
    if (!slider) return;
    if (!NSThread.isMainThread) {
        __weak UIView *weak=slider;
        dispatch_async(dispatch_get_main_queue(),^{ UIView *strong=weak; if (strong) AxsHomeBackdropGlassTestRh15VolumeReconcile(strong); });
        return;
    }
    if (AxsHomeBackdropGlassTestRh15VolumeBusy) return;
    AxsHomeBackdropGlassTestRh15VolumeBusy=YES;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try { AxsHomeBackdropGlassTestRh15VolumeReconcileOne(slider); }
    @catch (__unused NSException *e) {
        AxsHomeBackdropGlassTestRh15VolumeFail(@"reconcile-exception");
        AxsHomeBackdropGlassTestRh15VolumeDrop(slider);
    } @finally { [CATransaction commit]; AxsHomeBackdropGlassTestRh15VolumeBusy=NO; }
}

/* Install the complete recovered 24-hook Volume callback surface. Scalar and
 * geometry arguments stay typed so every trampoline preserves its UIKit ABI. */
typedef NS_ENUM(NSUInteger,AxsHomeBackdropGlassTestRh15VolumeHookKind) {
    AxsHomeBackdropGlassTestRh15VolumeHookNone,
    AxsHomeBackdropGlassTestRh15VolumeHookObject,
    AxsHomeBackdropGlassTestRh15VolumeHookBool,
    AxsHomeBackdropGlassTestRh15VolumeHookCGFloat,
    AxsHomeBackdropGlassTestRh15VolumeHookCGRect,
    AxsHomeBackdropGlassTestRh15VolumeHookCGPoint
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestRh15VolumeHookKind kind;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
    NSUInteger attempts;
    const char *failure;
} AxsHomeBackdropGlassTestRh15VolumeHook;
static AxsHomeBackdropGlassTestRh15VolumeHook AxsHomeBackdropGlassTestRh15VolumeHooks[]={
    {"MTMaterialView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"MTMaterialView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"MTMaterialView","setHidden:",AxsHomeBackdropGlassTestRh15VolumeHookBool},
    {"MTMaterialView","setFrame:",AxsHomeBackdropGlassTestRh15VolumeHookCGRect},
    {"MTMaterialView","setBounds:",AxsHomeBackdropGlassTestRh15VolumeHookCGRect},
    {"MTMaterialView","setCenter:",AxsHomeBackdropGlassTestRh15VolumeHookCGPoint},
    {"SBElasticSliderMaterialWrapperView","_setContinuousCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat},
    {"SBElasticSliderMaterialWrapperView","setContinuousCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat},
    {"SBElasticSliderMaterialWrapperView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"SBElasticSliderMaterialWrapperView","didAddSubview:",AxsHomeBackdropGlassTestRh15VolumeHookObject},
    {"SBElasticSliderMaterialWrapperView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"SBElasticSliderMaterialWrapperView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject},
    {"SBElasticSliderView","setContinuousSliderCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat},
    {"SBElasticSliderView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"SBElasticSliderView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"SBElasticSliderView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject},
    {"SBElasticVolumeSliderView","setContinuousSliderCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat},
    {"SBElasticVolumeSliderView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"SBElasticVolumeSliderView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"SBElasticVolumeSliderView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject},
    {"_CCUIBaseSliderContentView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"_CCUIBaseSliderContentView","didAddSubview:",AxsHomeBackdropGlassTestRh15VolumeHookObject},
    {"_CCUIBaseSliderContentView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone},
    {"_CCUIBaseSliderContentView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject}
};
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeHookCount=sizeof(AxsHomeBackdropGlassTestRh15VolumeHooks)/sizeof(AxsHomeBackdropGlassTestRh15VolumeHooks[0]);
static void AxsHomeBackdropGlassTestRh15VolumeReconcileObject(id object);
static BOOL AxsHomeBackdropGlassTestRh15VolumeHookSignature(Method m,AxsHomeBackdropGlassTestRh15VolumeHookKind kind) {
    char ret[32]={0},arg[128]={0};
    method_getReturnType(m,ret,sizeof(ret));
    if (ret[0]!='v' || method_getNumberOfArguments(m)!=(kind==AxsHomeBackdropGlassTestRh15VolumeHookNone?2:3)) return NO;
    if (kind==AxsHomeBackdropGlassTestRh15VolumeHookNone) return YES;
    method_getArgumentType(m,2,arg,sizeof(arg));
    switch (kind) {
        case AxsHomeBackdropGlassTestRh15VolumeHookObject: return arg[0]=='@';
        case AxsHomeBackdropGlassTestRh15VolumeHookBool: return arg[0]=='B' || arg[0]=='c' || arg[0]=='C';
        case AxsHomeBackdropGlassTestRh15VolumeHookCGFloat: return strcmp(arg,@encode(CGFloat))==0;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGRect: return strcmp(arg,@encode(CGRect))==0;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGPoint: return strcmp(arg,@encode(CGPoint))==0;
        case AxsHomeBackdropGlassTestRh15VolumeHookNone: return YES;
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeOwnsSelector(Class cls,SEL selector) {
    unsigned int count=0; Method *methods=class_copyMethodList(cls,&count); BOOL found=NO;
    for (unsigned int i=0;i<count;++i) if (method_getName(methods[i])==selector) { found=YES; break; }
    free(methods); return found;
}
static void AxsHomeBackdropGlassTestRh15VolumeHookAfter(id object) {
    if (!object) return;
    if (NSThread.isMainThread) { AxsHomeBackdropGlassTestRh15VolumeReconcileObject(object); return; }
    __weak id weakObject=object;
    dispatch_async(dispatch_get_main_queue(),^{ id strong=weakObject; if (strong) AxsHomeBackdropGlassTestRh15VolumeReconcileObject(strong); });
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeInstallHook(AxsHomeBackdropGlassTestRh15VolumeHook *h) {
    if (h->installed) return YES;
    ++h->attempts;
    Class cls=NSClassFromString([NSString stringWithUTF8String:h->className]);
    if (!cls) { h->failure="class-unavailable"; return NO; }
    if (![cls isSubclassOfClass:UIView.class]) { h->failure="not-a-view-class"; return NO; }
    SEL selector=sel_registerName(h->selectorName);
    Method method=class_getInstanceMethod(cls,selector);
    if (!method) { h->failure="selector-unavailable"; return NO; }
    if (!AxsHomeBackdropGlassTestRh15VolumeHookSignature(method,h->kind)) { h->failure="signature-mismatch"; return NO; }
    IMP prior=method_getImplementation(method); const char *types=method_getTypeEncoding(method);
    if (!prior || !types) { h->failure="missing-implementation"; return NO; }
    if (!AxsHomeBackdropGlassTestRh15VolumeOwnsSelector(cls,selector)) {
        if (!class_addMethod(cls,selector,prior,types)) { h->failure="cannot-materialize-inherited-method"; return NO; }
        method=class_getInstanceMethod(cls,selector);
        if (!method) { h->failure="materialized-method-missing"; return NO; }
    }
    h->owner=cls; h->selector=selector; h->original=prior;
    IMP replacement=NULL;
    switch (h->kind) {
        case AxsHomeBackdropGlassTestRh15VolumeHookNone:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object) {
                ((void(*)(id,SEL))h->original)(object,h->selector);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            });
            break;
        case AxsHomeBackdropGlassTestRh15VolumeHookObject:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,__unsafe_unretained id value) {
                ((void(*)(id,SEL,id))h->original)(object,h->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(value);
            });
            break;
        case AxsHomeBackdropGlassTestRh15VolumeHookBool:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,BOOL value) {
                BOOL delivered=value;
                if (!value && strcmp(h->className,"MTMaterialView")==0 &&
                    strcmp(h->selectorName,"setHidden:")==0 &&
                    AxsHomeBackdropGlassTestRh15VolumeOwnsHiddenMaterial(object)) delivered=YES;
                ((void(*)(id,SEL,BOOL))h->original)(object,h->selector,delivered);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            });
            break;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGFloat:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,CGFloat value) {
                ((void(*)(id,SEL,CGFloat))h->original)(object,h->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            });
            break;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGRect:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,CGRect value) {
                ((void(*)(id,SEL,CGRect))h->original)(object,h->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            });
            break;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGPoint:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,CGPoint value) {
                ((void(*)(id,SEL,CGPoint))h->original)(object,h->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            });
            break;
    }
    if (!replacement) { h->failure="trampoline-create-failed"; return NO; }
    h->replacement=replacement;
    method_setImplementation(method,replacement);
    h->installed=YES; h->failure=NULL;
    return YES;
}
static void AxsHomeBackdropGlassTestRh15VolumeInstallHooks(void) {
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestRh15VolumeHookCount;++i)
        AxsHomeBackdropGlassTestRh15VolumeInstallHook(&AxsHomeBackdropGlassTestRh15VolumeHooks[i]);
}
static void AxsHomeBackdropGlassTestRh15VolumeScanWindows(void) {
    NSMutableOrderedSet<UIWindow *> *windows=[NSMutableOrderedSet orderedSet];
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
        if ([scene isKindOfClass:UIWindowScene.class])
            [windows addObjectsFromArray:((UIWindowScene *)scene).windows];
    NSUInteger budget=1800;
    for (UIWindow *window in windows) {
        if (!budget) break;
        NSMutableArray<UIView *> *queue=[NSMutableArray arrayWithObject:window];
        for (NSUInteger i=0;i<queue.count && i<budget;++i) {
            UIView *view=queue[i]; --budget;
            if (AxsHomeBackdropGlassTestRh15VolumeIs(view,@"SBElasticVolumeSliderView"))
                AxsHomeBackdropGlassTestRh15VolumeReconcile(view);
            if (AxsHomeBackdropGlassTestRh15VolumeOwn(view)) continue;
            for (UIView *child in view.subviews.copy) {
                if (queue.count>=budget+1800) break;
                [queue addObject:child];
            }
        }
    }
}
static void AxsHomeBackdropGlassTestRh15VolumeRefreshMain(void) {
    AxsHomeBackdropGlassTestRh15VolumeInstallHooks();
    AxsHomeBackdropGlassTestRh15VolumeApplySettings(AxsHomeBackdropGlassTestCurrentSettings());
    AxsHomeBackdropGlassTestRh15VolumeScanWindows();
    for (UIView *slider in AxsHomeBackdropGlassTestRh15VolumeSliders.allObjects.copy)
        AxsHomeBackdropGlassTestRh15VolumeReconcile(slider);
}
static void AxsHomeBackdropGlassTestRh15VolumeRunMain(dispatch_block_t block) {
    if (NSThread.isMainThread) block(); else dispatch_async(dispatch_get_main_queue(),block);
}
void AxsHomeBackdropGlassTestRh15VolumeInstall(void) {
    AxsHomeBackdropGlassTestRh15VolumeRunMain(^{
        AxsHomeBackdropGlassTestRh15VolumeInstalled=YES;
        AxsHomeBackdropGlassTestRh15VolumeRefreshMain();
    });
}
void AxsHomeBackdropGlassTestRh15VolumeRefresh(void) {
    AxsHomeBackdropGlassTestRh15VolumeRunMain(^{
        if (!AxsHomeBackdropGlassTestRh15VolumeInstalled) AxsHomeBackdropGlassTestRh15VolumeInstalled=YES;
        AxsHomeBackdropGlassTestRh15VolumeRefreshMain();
    });
}
void AxsHomeBackdropGlassTestRh15VolumeUninstall(void) {
    AxsHomeBackdropGlassTestRh15VolumeRunMain(^{
        AxsHomeBackdropGlassTestRh15VolumeInstalled=NO;
        for (UIView *slider in AxsHomeBackdropGlassTestRh15VolumeSliders.allObjects.copy)
            AxsHomeBackdropGlassTestRh15VolumeDrop(slider);
    });
}
static NSDictionary *AxsHomeBackdropGlassTestRh15VolumeStatusMain(void) {
    NSUInteger hooks=0,attempts=0,hookFailures=0;
    NSMutableArray *hookList=[NSMutableArray array];
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestRh15VolumeHookCount;++i) {
        AxsHomeBackdropGlassTestRh15VolumeHook *h=&AxsHomeBackdropGlassTestRh15VolumeHooks[i];
        hooks+=h->installed?1:0; attempts+=h->attempts; hookFailures+=(h->failure && h->attempts)?1:0;
        [hookList addObject:@{@"class":[NSString stringWithUTF8String:h->className],
            @"selector":[NSString stringWithUTF8String:h->selectorName],@"installed":@(h->installed),
            @"attempts":@(h->attempts),@"failure":h->failure?[NSString stringWithUTF8String:h->failure]:@""}];
    }
    NSUInteger active=0,ready=0;
    for (UIView *slider in AxsHomeBackdropGlassTestRh15VolumeSliders.allObjects) {
        AxsHomeBackdropGlassTestRh15VolumeAttachment *s=objc_getAssociatedObject(slider,&AxsHomeBackdropGlassTestRh15VolumeStateKey);
        if (s) { ++active; if (s.ready && [s.glass axs_homeBackdropNativeReady]) ++ready; }
    }
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    return @{@"installed":@(AxsHomeBackdropGlassTestRh15VolumeInstalled),@"enabled":@(settings.enabled&&settings.volumeHUDEnabled),
        @"hookCount":@(AxsHomeBackdropGlassTestRh15VolumeHookCount),@"hooksInstalled":@(hooks),
        @"hookAttempts":@(attempts),@"hookFailures":@(hookFailures),@"hooks":hookList,
        @"events":@(AxsHomeBackdropGlassTestRh15VolumeEvents),@"matchedSliders":@(AxsHomeBackdropGlassTestRh15VolumeMatches),
        @"activeAttachments":@(active),@"nativeReady":@(ready),@"readyTransitions":@(AxsHomeBackdropGlassTestRh15VolumeReadyEvents),
        @"failures":@(AxsHomeBackdropGlassTestRh15VolumeFailures),@"failureReasons":[AxsHomeBackdropGlassTestRh15VolumeFailureReasons copy] ?: @{},
        @"restores":@(AxsHomeBackdropGlassTestRh15VolumeRestores),@"lastFailure":AxsHomeBackdropGlassTestRh15VolumeLastFailure ?: @"",
        @"renderer":@"AxsHomeBackdropGlassTestNativeView",@"readinessKind":@"structural-ca-only"};
}
NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestRh15VolumeStatus(void) {
    __block NSDictionary *snapshot=nil;
    void (^read)(void)=^{ snapshot=AxsHomeBackdropGlassTestRh15VolumeStatusMain(); };
    if (NSThread.isMainThread) read(); else dispatch_sync(dispatch_get_main_queue(),read);
    return snapshot ?: @{};
}
