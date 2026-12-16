#import "AxsHomeBackdropGlassTestAperturePackageLayers.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestDiagnosticStore.h"
#import <CoreImage/CoreImage.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <math.h>
#include <string.h>

/*
 * Narrow port of Liquidify's CAPackage route:
 * LiquidifyAperturePackageHooksRecovery.m, original ranges 0x261b8,
 * 0x262f0, 0x2633c, 0x26388, 0x263c8, 0x26408, 0x267dc,
 * 0x26978, 0x26b1c, and 0x26e14. Keep this separate from the host/glass
 * callbacks: it changes only the original package layer tree.
 */
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestPackageHookKind) {
    AxsHomeBackdropGlassTestPackageHookIntrinsicSize,
    AxsHomeBackdropGlassTestPackageHookSizeThatFits,
    AxsHomeBackdropGlassTestPackageHookDidMove,
    AxsHomeBackdropGlassTestPackageHookLayout
};
typedef struct {
    const char *selectorName;
    AxsHomeBackdropGlassTestPackageHookKind kind;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
    NSInteger diagnosticStatus;
} AxsHomeBackdropGlassTestPackageHookSlot;

#define AXS_PACKAGE_HOOK(name, hookKind) { name, hookKind, NULL, NULL, NULL, NO, -1 }
static AxsHomeBackdropGlassTestPackageHookSlot AxsHomeBackdropGlassTestPackageHooks[] = {
    AXS_PACKAGE_HOOK("intrinsicContentSize", AxsHomeBackdropGlassTestPackageHookIntrinsicSize),
    AXS_PACKAGE_HOOK("sizeThatFits:", AxsHomeBackdropGlassTestPackageHookSizeThatFits),
    AXS_PACKAGE_HOOK("didMoveToWindow", AxsHomeBackdropGlassTestPackageHookDidMove),
    AXS_PACKAGE_HOOK("layoutSubviews", AxsHomeBackdropGlassTestPackageHookLayout)
};
#undef AXS_PACKAGE_HOOK

static const char *AxsHomeBackdropGlassTestPackageUnqualify(const char *type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static BOOL AxsHomeBackdropGlassTestPackageSignatureMatches(
        Method method, AxsHomeBackdropGlassTestPackageHookKind kind) {
    if (!method) return NO;
    unsigned int expectedArguments = kind == AxsHomeBackdropGlassTestPackageHookSizeThatFits ? 3 : 2;
    if (method_getNumberOfArguments(method) != expectedArguments) return NO;
    char returnType[128] = {0}, selfType[32] = {0}, commandType[32] = {0}, argumentType[128] = {0};
    method_getReturnType(method, returnType, sizeof(returnType));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, commandType, sizeof(commandType));
    const char *ret = AxsHomeBackdropGlassTestPackageUnqualify(returnType);
    const char *self = AxsHomeBackdropGlassTestPackageUnqualify(selfType);
    const char *command = AxsHomeBackdropGlassTestPackageUnqualify(commandType);
    if (!ret || !self || !command || self[0] != '@' || command[0] != ':') return NO;
    if (kind == AxsHomeBackdropGlassTestPackageHookIntrinsicSize) {
        return strcmp(ret, @encode(CGSize)) == 0;
    }
    if (kind == AxsHomeBackdropGlassTestPackageHookSizeThatFits) {
        method_getArgumentType(method, 2, argumentType, sizeof(argumentType));
        const char *argument = AxsHomeBackdropGlassTestPackageUnqualify(argumentType);
        return argument && strcmp(ret, @encode(CGSize)) == 0 &&
            strcmp(argument, @encode(CGSize)) == 0;
    }
    return ret[0] == 'v';
}

static const void *AxsHomeBackdropGlassTestPackageMaskCacheKey =
    &AxsHomeBackdropGlassTestPackageMaskCacheKey;
static CIContext *AxsHomeBackdropGlassTestPackageImageContext;
static dispatch_once_t AxsHomeBackdropGlassTestPackageImageContextOnce;

static char AxsHomeBackdropGlassTestPackageJournalKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestPackageHosts;
static NSUInteger AxsHomeBackdropGlassTestPackageDiagnosticSamples;
static NSMutableDictionary<NSString *, NSNumber *> *AxsHomeBackdropGlassTestPackageDiagnosticLastSample;
static dispatch_once_t AxsHomeBackdropGlassTestPackageDiagnosticHookHitOnce[4];
static BOOL AxsHomeBackdropGlassTestPackageDiagnosticMissingClassLogged;
static BOOL AxsHomeBackdropGlassTestPackageDiagnosticClassFoundLogged;
static const NSUInteger AxsHomeBackdropGlassTestPackageDiagnosticSampleLimit = 8;
static const NSUInteger AxsHomeBackdropGlassTestPackageDiagnosticLayerLimit = 24;
static dispatch_once_t AxsHomeBackdropGlassTestPackageDiagnosticApertureHitOnce[7];
static NSMutableDictionary<NSString *, NSNumber *> *AxsHomeBackdropGlassTestPackageDiagnosticApertureLastSample;
static NSUInteger AxsHomeBackdropGlassTestPackageDiagnosticApertureSamples;
static int AxsHomeBackdropGlassTestPackageDiagnosticApertureInstallState[7] = {-1,-1,-1,-1,-1,-1,-1};
static const NSUInteger AxsHomeBackdropGlassTestPackageDiagnosticApertureScanLimit = 8;
static const NSUInteger AxsHomeBackdropGlassTestPackageDiagnosticApertureViewLimit = 256;
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestPackageMode) {
    AxsHomeBackdropGlassTestPackageModeNone,
    AxsHomeBackdropGlassTestPackageModeButton,
    AxsHomeBackdropGlassTestPackageModeCompact
};
@interface AxsHomeBackdropGlassTestPackageChange : NSObject
@property(nonatomic, strong) CALayer *target;
@property(nonatomic, copy) NSString *key;
@property(nonatomic, strong) id original;
@property(nonatomic, strong) id applied;
@property(nonatomic) BOOL installed;
@property(nonatomic) NSUInteger generation;
@end
@implementation AxsHomeBackdropGlassTestPackageChange
@end
@interface AxsHomeBackdropGlassTestPackageJournal : NSObject
@property(nonatomic, weak) UIView *host;
@property(nonatomic, weak) CALayer *root;
@property(nonatomic, weak) CALayer *torch;
@property(nonatomic, weak) CALayer *baked;
@property(nonatomic, weak) CALayer *lens;
@property(nonatomic, weak) CALayer *body;
@property(nonatomic) AxsHomeBackdropGlassTestPackageMode mode;
@property(nonatomic) NSUInteger generation;
@property(nonatomic, strong) NSMutableArray<AxsHomeBackdropGlassTestPackageChange *> *changes;
@end
@implementation AxsHomeBackdropGlassTestPackageJournal
@end

static dispatch_queue_t AxsHomeBackdropGlassTestPackageDiagnosticQueue;
static dispatch_once_t AxsHomeBackdropGlassTestPackageDiagnosticQueueOnce;
static NSMutableString *AxsHomeBackdropGlassTestPackageDiagnosticBuffer;
static BOOL AxsHomeBackdropGlassTestPackageDiagnosticFlushScheduled;
static const NSUInteger AxsHomeBackdropGlassTestPackageDiagnosticBufferLimit =
    AxsHomeBackdropGlassTestDiagnosticTextLimit;
static NSUserDefaults *AxsHomeBackdropGlassTestPackageDiagnosticDefaults(void) {
    return AxsHomeBackdropGlassTestDiagnosticStore();
}
static void AxsHomeBackdropGlassTestPackageDiagnosticFlush(void) {
    @autoreleasepool {
        @try {
            if (!AxsHomeBackdropGlassTestPackageDiagnosticBuffer) return;
            NSUserDefaults *defaults = AxsHomeBackdropGlassTestPackageDiagnosticDefaults();
            [defaults setObject:[AxsHomeBackdropGlassTestPackageDiagnosticBuffer copy]
                         forKey:AxsHomeBackdropGlassTestDiagnosticLogKey()];
            if (![defaults synchronize])
                NSLog(@"[AXS-RH26-STORE] synchronize-failed");
        } @catch (__unused NSException *exception) {
            NSLog(@"[AXS-RH26-STORE] flush-exception");
        } @finally {
            AxsHomeBackdropGlassTestPackageDiagnosticFlushScheduled = NO;
        }
    }
}
static void AxsHomeBackdropGlassTestPackageDiagnosticAppend(NSString *message) {
    if (!AxsHomeBackdropGlassTestPackageDiagnosticBuffer) {
        AxsHomeBackdropGlassTestPackageDiagnosticBuffer = [NSMutableString string];
        NSString *prior = [AxsHomeBackdropGlassTestPackageDiagnosticDefaults()
            stringForKey:AxsHomeBackdropGlassTestDiagnosticLogKey()];
        if (prior.length <= AxsHomeBackdropGlassTestPackageDiagnosticBufferLimit && prior.length)
            [AxsHomeBackdropGlassTestPackageDiagnosticBuffer appendString:prior];
        NSDateFormatter *formatter = [NSDateFormatter new];
        formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        formatter.dateFormat = @"yyyy-MM-dd'T'HH:mm:ssZZZZZ";
        [AxsHomeBackdropGlassTestPackageDiagnosticBuffer appendFormat:
            @"\n[RH29-SESSION] %@\n", [formatter stringFromDate:[NSDate date]]];
    }
    [AxsHomeBackdropGlassTestPackageDiagnosticBuffer appendString:message];
    [AxsHomeBackdropGlassTestPackageDiagnosticBuffer appendString:@"\n"];
    NSUInteger overflow = AxsHomeBackdropGlassTestPackageDiagnosticBuffer.length -
        MIN(AxsHomeBackdropGlassTestPackageDiagnosticBuffer.length,
            AxsHomeBackdropGlassTestPackageDiagnosticBufferLimit);
    if (overflow) {
        NSRange search = NSMakeRange(MIN(overflow, AxsHomeBackdropGlassTestPackageDiagnosticBuffer.length - 1),
            AxsHomeBackdropGlassTestPackageDiagnosticBuffer.length -
            MIN(overflow, AxsHomeBackdropGlassTestPackageDiagnosticBuffer.length - 1));
        NSRange newline = [AxsHomeBackdropGlassTestPackageDiagnosticBuffer rangeOfString:@"\n" options:0 range:search];
        NSUInteger trim = newline.location == NSNotFound ? overflow : newline.location + 1;
        [AxsHomeBackdropGlassTestPackageDiagnosticBuffer deleteCharactersInRange:NSMakeRange(0, trim)];
    }
    if (!AxsHomeBackdropGlassTestPackageDiagnosticFlushScheduled) {
        AxsHomeBackdropGlassTestPackageDiagnosticFlushScheduled = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(250 * NSEC_PER_MSEC)),
            AxsHomeBackdropGlassTestPackageDiagnosticQueue, ^{
                AxsHomeBackdropGlassTestPackageDiagnosticFlush();
            });
    }
}
static void AxsHomeBackdropGlassTestPackageDiagnosticLog(NSString *message) {
    if (!message) return;
    dispatch_once(&AxsHomeBackdropGlassTestPackageDiagnosticQueueOnce, ^{
        AxsHomeBackdropGlassTestPackageDiagnosticQueue =
            dispatch_queue_create("com.axs.home-backdrop-glass-test.rh26-diagnostic", DISPATCH_QUEUE_SERIAL);
    });
    dispatch_async(AxsHomeBackdropGlassTestPackageDiagnosticQueue, ^{
        @autoreleasepool {
            NSLog(@"%@", message);
            @try {
                AxsHomeBackdropGlassTestPackageDiagnosticAppend(message);
            } @catch (__unused NSException *exception) {
                NSLog(@"[AXS-RH26-STORE] append-exception");
            }
        }
    });
}
#define AXS_RH27_DIAGNOSTIC_LOG(...) \
    AxsHomeBackdropGlassTestPackageDiagnosticLog([NSString stringWithFormat:__VA_ARGS__])
#define AXS_RH25_DIAGNOSTIC_LOG(...) AXS_RH27_DIAGNOSTIC_LOG(__VA_ARGS__)
void AxsHomeBackdropGlassTestDiagnosticApertureRecord(NSString *message) {
    @try {
        if (![message isKindOfClass:NSString.class]) return;
        NSString *bounded = message.length > 2048 ? [message substringToIndex:2048] : message;
        AxsHomeBackdropGlassTestPackageDiagnosticLog(bounded);
    } @catch (__unused NSException *exception) { }
}
static NSInteger AxsHomeBackdropGlassTestDiagnosticApertureHookIndex(
        const char *className, const char *selectorName) {
    static const char *classes[] = {
        "SBSystemApertureViewController", "SBSystemApertureContainerView",
        "SBSystemApertureContainerView", "_SBSystemApertureMagiciansCurtainView",
        "_SBSystemApertureMagiciansCurtainView", "_SBSystemApertureMagiciansCurtainView",
        "_SBSystemApertureMagiciansCurtainView"};
    static const char *selectors[] = {"viewDidLayoutSubviews", "didMoveToWindow", "layoutSubviews",
        "didMoveToWindow", "layoutSubviews", "setHidden:", "setAlpha:"};
    if (!className || !selectorName) return -1;
    for (NSUInteger index = 0; index < sizeof(selectors) / sizeof(selectors[0]); ++index)
        if (strcmp(className, classes[index]) == 0 &&
            strcmp(selectorName, selectors[index]) == 0) return (NSInteger)index;
    return -1;
}
void AxsHomeBackdropGlassTestDiagnosticApertureHookStatus(
        const char *className, const char *selectorName, BOOL installed) {
    NSInteger index = AxsHomeBackdropGlassTestDiagnosticApertureHookIndex(className, selectorName);
    if (index < 0) return;
    @synchronized ([AxsHomeBackdropGlassTestPackageJournal class]) {
        int next = installed ? 1 : 0;
        if (AxsHomeBackdropGlassTestPackageDiagnosticApertureInstallState[index] == next) return;
        AxsHomeBackdropGlassTestPackageDiagnosticApertureInstallState[index] = next;
    }
    AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] APERTURE_HOOK_INSTALL class=%s selector=%s status=%@",
        className, selectorName, installed ? @"installed" : @"not-installed");
}
void AxsHomeBackdropGlassTestDiagnosticApertureEvent(
        id object, const char *className, const char *selectorName) {
    NSInteger index = AxsHomeBackdropGlassTestDiagnosticApertureHookIndex(className, selectorName);
    if (index < 0 || !object) return;
    dispatch_once(&AxsHomeBackdropGlassTestPackageDiagnosticApertureHitOnce[index], ^{
        AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] APERTURE_HOOK_HIT class=%s selector=%s object=%p actualClass=%@",
            className, selectorName, (void *)object, NSStringFromClass(object_getClass(object)));
    });
}
static void AxsHomeBackdropGlassTestPackageDiagnosticLayerTree(
    CALayer *layer, NSUInteger depth, NSUInteger *budget);
static BOOL AxsHomeBackdropGlassTestPackageDiagnosticShouldScanApertureRoot(UIView *root) {
    if (!root || !NSThread.isMainThread ||
        AxsHomeBackdropGlassTestPackageDiagnosticApertureSamples >=
            AxsHomeBackdropGlassTestPackageDiagnosticApertureScanLimit) return NO;
    if (!AxsHomeBackdropGlassTestPackageDiagnosticApertureLastSample)
        AxsHomeBackdropGlassTestPackageDiagnosticApertureLastSample = [NSMutableDictionary dictionary];
    NSString *key = [NSString stringWithFormat:@"%p", root];
    NSTimeInterval now = CACurrentMediaTime();
    NSTimeInterval last = AxsHomeBackdropGlassTestPackageDiagnosticApertureLastSample[key].doubleValue;
    if (last > 0.0 && now - last < 1.0) return NO;
    AxsHomeBackdropGlassTestPackageDiagnosticApertureLastSample[key] = @(now);
    ++AxsHomeBackdropGlassTestPackageDiagnosticApertureSamples;
    return YES;
}
static NSString *AxsHomeBackdropGlassTestPackageColorSummary(CALayer *layer);
static void AxsHomeBackdropGlassTestPackageDiagnosticViewTree(
        UIView *view, NSUInteger depth, NSUInteger *budget) {
    if (!view || !budget || !*budget || depth > 8) return;
    @try {
        --*budget;
        AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] APERTURE_VIEW depth=%lu ptr=%p class=%@ frame=%@ bounds=%@ hidden=%d alpha=%.2f bg=%@ subviews=%lu",
            (unsigned long)depth, (void *)view, NSStringFromClass([view class]),
            NSStringFromCGRect(view.frame), NSStringFromCGRect(view.bounds), (int)view.hidden,
            (double)view.alpha, AxsHomeBackdropGlassTestPackageColorSummary(view.layer),
            (unsigned long)view.subviews.count);
        NSArray<UIView *> *children = view.subviews;
        NSUInteger childLimit = MIN(children.count, *budget);
        for (NSUInteger index = 0; index < childLimit && *budget; ++index)
            AxsHomeBackdropGlassTestPackageDiagnosticViewTree(children[index], depth + 1, budget);
    } @catch (__unused NSException *exception) {
        AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] aperture-view-snapshot-exception depth=%lu",
            (unsigned long)depth);
    }
}
static void AxsHomeBackdropGlassTestPackageDiagnosticCollectPackageViews(
        UIView *view, NSUInteger depth, NSUInteger *budget, NSMutableArray<UIView *> *matches) {
    if (!view || !budget || !*budget || depth > 10 || matches.count >= 4) return;
    --*budget;
    Class packageClass = objc_getClass("_SBUISystemApertureCAPackageView");
    if (packageClass && [view isKindOfClass:packageClass] && matches.count < 4)
        [matches addObject:view];
    NSArray<UIView *> *children = view.subviews;
    NSUInteger childLimit = MIN(children.count, *budget);
    for (NSUInteger index = 0; index < childLimit && *budget; ++index)
        AxsHomeBackdropGlassTestPackageDiagnosticCollectPackageViews(
            children[index], depth + 1, budget, matches);
}
void AxsHomeBackdropGlassTestDiagnosticScanApertureRoot(id value, const char *eventName) {
    @try {
        if (![value isKindOfClass:UIView.class] || !NSThread.isMainThread) return;
        UIView *root = value;
        if (!root.window) return;
        AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
        if (!settings.enabled || !settings.dynamicIslandEnabled ||
            !AxsHomeBackdropGlassTestPackageDiagnosticShouldScanApertureRoot(root)) return;
        NSUInteger viewBudget = AxsHomeBackdropGlassTestPackageDiagnosticApertureViewLimit;
        NSUInteger viewTraceBudget = 48;
        AxsHomeBackdropGlassTestPackageDiagnosticViewTree(root, 0, &viewTraceBudget);
        NSMutableArray<UIView *> *matches = [NSMutableArray array];
        AxsHomeBackdropGlassTestPackageDiagnosticCollectPackageViews(root, 0, &viewBudget, matches);
        AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] APERTURE_SCAN event=%s root=%p class=%@ bounds=%@ window=%d viewsVisited=%lu packageViews=%lu remainingBudget=%lu",
            eventName ?: "unknown", (void *)root, NSStringFromClass([root class]),
            NSStringFromCGRect(root.bounds), (int)(root.window != nil),
            (unsigned long)(AxsHomeBackdropGlassTestPackageDiagnosticApertureViewLimit - viewBudget),
            (unsigned long)matches.count, (unsigned long)viewBudget);
        NSUInteger remainingLayerBudget = AxsHomeBackdropGlassTestPackageDiagnosticLayerLimit;
        NSUInteger rootLayerBudget = matches.count ? MIN((NSUInteger)6, remainingLayerBudget)
            : remainingLayerBudget;
        NSUInteger rootLayerBudgetBefore = rootLayerBudget;
        AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] APERTURE_ROOT_LAYER root=%p budget=%lu",
            (void *)root, (unsigned long)rootLayerBudget);
        AxsHomeBackdropGlassTestPackageDiagnosticLayerTree(root.layer, 0, &rootLayerBudget);
        remainingLayerBudget -= rootLayerBudgetBefore - rootLayerBudget;
        if (matches.count) {
            for (NSUInteger index = 0; index < matches.count && remainingLayerBudget; ++index) {
                UIView *host = matches[index];
                UIView *parent = host.superview;
                UIView *grandparent = parent.superview;
                CALayer *first = host.layer.sublayers.firstObject;
                NSString *rootName = first.name.length > 80
                    ? [[first.name substringToIndex:80] stringByAppendingString:@"…"]
                    : (first.name ?: @"-");
                AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] APERTURE_PACKAGE host=%p bounds=%@ parent=%@ grandparent=%@ rootName=%@",
                    (void *)host, NSStringFromCGRect(host.bounds), NSStringFromClass([parent class]),
                    NSStringFromClass([grandparent class]), rootName);
                NSUInteger remainingHosts = matches.count - index;
                NSUInteger perHostBudget = remainingHosts > 1
                    ? MAX(4, remainingLayerBudget / remainingHosts) : remainingLayerBudget;
                perHostBudget = MIN(perHostBudget, remainingLayerBudget);
                NSUInteger before = perHostBudget;
                AxsHomeBackdropGlassTestPackageDiagnosticLayerTree(host.layer, 0, &perHostBudget);
                remainingLayerBudget -= before - perHostBudget;
            }
        }
    } @catch (__unused NSException *exception) {
        @try {
            AXS_RH27_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] aperture-scan-exception event=%s",
                eventName ?: "unknown");
        } @catch (__unused NSException *loggingException) { }
    }
}
static NSString *AxsHomeBackdropGlassTestPackageModeName(AxsHomeBackdropGlassTestPackageMode mode) {
    switch (mode) {
        case AxsHomeBackdropGlassTestPackageModeButton: return @"button";
        case AxsHomeBackdropGlassTestPackageModeCompact: return @"compact";
        default: return @"none";
    }
}
static BOOL AxsHomeBackdropGlassTestPackageDiagnosticShouldSample(UIView *host) {
    if (!host || !NSThread.isMainThread ||
        AxsHomeBackdropGlassTestPackageDiagnosticSamples >= AxsHomeBackdropGlassTestPackageDiagnosticSampleLimit)
        return NO;
    if (!AxsHomeBackdropGlassTestPackageDiagnosticLastSample)
        AxsHomeBackdropGlassTestPackageDiagnosticLastSample = [NSMutableDictionary dictionary];
    NSString *key = [NSString stringWithFormat:@"%p", host];
    NSTimeInterval now = CACurrentMediaTime();
    NSTimeInterval last = AxsHomeBackdropGlassTestPackageDiagnosticLastSample[key].doubleValue;
    if (last > 0.0 && now - last < 1.0) return NO;
    AxsHomeBackdropGlassTestPackageDiagnosticLastSample[key] = @(now);
    ++AxsHomeBackdropGlassTestPackageDiagnosticSamples;
    return YES;
}
static NSString *AxsHomeBackdropGlassTestPackageColorSummary(CALayer *layer) {
    CGColorRef color = layer.backgroundColor;
    if (!color) return @"none";
    size_t count = CGColorGetNumberOfComponents(color);
    const CGFloat *components = CGColorGetComponents(color);
    if (!components || count == 0) return @"unreadable";
    NSMutableArray<NSString *> *values = [NSMutableArray arrayWithCapacity:MIN(count, 4)];
    for (size_t i = 0; i < count && i < 4; ++i)
        [values addObject:[NSString stringWithFormat:@"%.2f", (double)components[i]]];
    CGColorSpaceRef colorSpace = CGColorGetColorSpace(color);
    NSNumber *model = colorSpace ? @(CGColorSpaceGetModel(colorSpace)) : @(-1);
    return [NSString stringWithFormat:@"%@:[%@]", model,
        [values componentsJoinedByString:@","]];
}
static void AxsHomeBackdropGlassTestPackageDiagnosticLayerTree(
        CALayer *layer, NSUInteger depth, NSUInteger *budget) {
    if (!layer || !budget || !*budget || depth > 5) return;
    @try {
        --*budget;
        id contents = layer.contents;
        NSString *contentsClass = contents ? NSStringFromClass([contents class]) : @"none";
        NSString *name = layer.name.length ? layer.name : @"-";
        if (name.length > 80) name = [[name substringToIndex:80] stringByAppendingString:@"…"];
        AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] layer depth=%lu ptr=%p class=%@ name=%@ bounds=%@ pos=(%.1f,%.1f) hidden=%d opacity=%.2f bg=%@ contentsClass=%@ mask=%@ sublayers=%lu",
            (unsigned long)depth, (void *)layer, NSStringFromClass([layer class]), name,
            NSStringFromCGRect(layer.bounds), (double)layer.position.x, (double)layer.position.y,
            (int)layer.hidden, (double)layer.opacity,
            AxsHomeBackdropGlassTestPackageColorSummary(layer), contentsClass,
            layer.mask ? NSStringFromClass([layer.mask class]) : @"none",
            (unsigned long)layer.sublayers.count);
        if (layer.mask && *budget)
            AxsHomeBackdropGlassTestPackageDiagnosticLayerTree(layer.mask, depth + 1, budget);
        NSArray<CALayer *> *children = layer.sublayers;
        NSUInteger childLimit = MIN(children.count, *budget);
        for (NSUInteger index = 0; index < childLimit; ++index) {
            if (!*budget) break;
            AxsHomeBackdropGlassTestPackageDiagnosticLayerTree(children[index], depth + 1, budget);
        }
    } @catch (__unused NSException *exception) {
        AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH27-DIAG] layer-snapshot-exception depth=%lu", (unsigned long)depth);
    }
}
static void AxsHomeBackdropGlassTestPackageDiagnosticSnapshot(
        UIView *host, CALayer *root, AxsHomeBackdropGlassTestPackageJournal *journal,
        AxsHomeBackdropGlassTestPackageMode mode, const char *hookName,
        NSString *phase, BOOL featureActive, BOOL buttonGate, BOOL compactGate, BOOL rootNamed) {
    @try {
    NSMutableArray<NSString *> *ancestors = [NSMutableArray array];
    UIView *parent = host.superview;
    for (NSUInteger index = 0; parent && index < 5; ++index, parent = parent.superview)
        [ancestors addObject:[NSString stringWithFormat:@"%@:%@",
            NSStringFromClass([parent class]), NSStringFromCGRect(parent.bounds)]];
    CALayer *treeRoot = root ?: host.layer;
    AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH25-DIAG] SNAP phase=%@ hook=%s host=%p class=%@ frame=%@ bounds=%@ window=%d feature=%d ancestors=%@ mode=%@ rootNamed=%d buttonGate=%d compactGate=%d journalMode=%@ journalGeneration=%lu journalChanges=%lu",
        phase, hookName ?: "unknown", (void *)host, NSStringFromClass([host class]),
        NSStringFromCGRect(host.frame), NSStringFromCGRect(host.bounds), (int)(host.window != nil), (int)featureActive,
        [ancestors componentsJoinedByString:@" > "], AxsHomeBackdropGlassTestPackageModeName(mode),
        (int)rootNamed, (int)buttonGate, (int)compactGate,
        journal ? AxsHomeBackdropGlassTestPackageModeName(journal.mode) : @"none",
        (unsigned long)journal.generation, (unsigned long)journal.changes.count);
    NSUInteger budget = AxsHomeBackdropGlassTestPackageDiagnosticLayerLimit;
    AxsHomeBackdropGlassTestPackageDiagnosticLayerTree(treeRoot, 0, &budget);
    } @catch (__unused NSException *exception) {
        AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH25-DIAG] snapshot-exception phase=%@", phase);
    }
}
static void AxsHomeBackdropGlassTestPackageDiagnosticHookHit(
        AxsHomeBackdropGlassTestPackageHookSlot *slot, id object) {
    if (!slot || !object) return;
    @try {
        NSUInteger count = sizeof(AxsHomeBackdropGlassTestPackageHooks) /
            sizeof(AxsHomeBackdropGlassTestPackageHooks[0]);
        for (NSUInteger index = 0; index < count; ++index) {
            if (&AxsHomeBackdropGlassTestPackageHooks[index] != slot) continue;
            dispatch_once(&AxsHomeBackdropGlassTestPackageDiagnosticHookHitOnce[index], ^{
                NSString *bounds = @"deferred-to-main-snapshot";
                if (NSThread.isMainThread && [object isKindOfClass:UIView.class])
                    bounds = NSStringFromCGRect([(UIView *)object bounds]);
                AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH25-DIAG] HOOK_HIT selector=%s host=%p class=%@ bounds=%@",
                    slot->selectorName, (void *)object, NSStringFromClass(object_getClass(object)), bounds);
            });
            return;
        }
    } @catch (__unused NSException *exception) {
        AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH25-DIAG] hook-hit-snapshot-exception");
    }
}
static void AxsHomeBackdropGlassTestPackageDiagnosticInstallStatus(
        AxsHomeBackdropGlassTestPackageHookSlot *slot, NSInteger status, NSString *reason) {
    if (!slot || slot->diagnosticStatus == status) return;
    slot->diagnosticStatus = status;
    AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH25-DIAG] HOOK_INSTALL selector=%s status=%@ reason=%@",
        slot->selectorName, status == 2 ? @"installed" : @"failed",
        reason ?: @"none");
}

static BOOL AxsHomeBackdropGlassTestPackageEqual(id a, id b) {
    return a == b || (a && b && [a isEqual:b]);
}
static BOOL AxsHomeBackdropGlassTestPackageChangeEqual(
        AxsHomeBackdropGlassTestPackageChange *change, id a, id b) {
    if ([change.key isEqualToString:@"contents"]) return a == b;
    return AxsHomeBackdropGlassTestPackageEqual(a, b);
}
static id AxsHomeBackdropGlassTestPackageRead(CALayer *layer, NSString *key) {
    if (!layer || !key) return nil;
    @try {
        if ([key isEqualToString:@"backgroundColor"])
            return layer.backgroundColor ? (__bridge id)layer.backgroundColor : NSNull.null;
        if ([key isEqualToString:@"hidden"]) return @(layer.hidden);
        if ([key isEqualToString:@"contents"]) return layer.contents ?: NSNull.null;
    } @catch (__unused NSException *exception) { }
    return nil;
}
static BOOL AxsHomeBackdropGlassTestPackageWrite(CALayer *layer, NSString *key, id value) {
    if (!layer || !key || !value) return NO;
    @try {
        if ([key isEqualToString:@"backgroundColor"]) {
            layer.backgroundColor = value == NSNull.null ? NULL : (__bridge CGColorRef)value;
            return YES;
        }
        if ([key isEqualToString:@"hidden"]) {
            layer.hidden = [value boolValue];
            return YES;
        }
        if ([key isEqualToString:@"contents"]) {
            layer.contents = value == NSNull.null ? nil : value;
            return YES;
        }
    } @catch (__unused NSException *exception) { }
    return NO;
}
static void AxsHomeBackdropGlassTestPackageClearMaskCache(
        CALayer *layer, AxsHomeBackdropGlassTestPackageChange *change) {
    if (layer && change && [change.key isEqualToString:@"contents"] &&
        objc_getAssociatedObject(layer, AxsHomeBackdropGlassTestPackageMaskCacheKey) == change.applied)
        objc_setAssociatedObject(layer, AxsHomeBackdropGlassTestPackageMaskCacheKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
/* Compare-before-restore. A value UIKit/another tweak replaced is relinquished. */
static BOOL AxsHomeBackdropGlassTestPackageRestoreChanges(
        NSMutableArray<AxsHomeBackdropGlassTestPackageChange *> *changes,
        BOOL onlyUnseen, NSUInteger generation) {
    BOOL complete = YES;
    for (NSInteger index = (NSInteger)changes.count - 1; index >= 0; --index) {
        AxsHomeBackdropGlassTestPackageChange *change = changes[(NSUInteger)index];
        if (onlyUnseen && change.generation == generation) continue;
        CALayer *layer = change.target;
        if (!layer) { [changes removeObjectAtIndex:(NSUInteger)index]; continue; }
        id current = AxsHomeBackdropGlassTestPackageRead(layer, change.key);
        if (!current) { complete = NO; continue; }
        if (!change.installed || !AxsHomeBackdropGlassTestPackageChangeEqual(change, current, change.applied) ||
            AxsHomeBackdropGlassTestPackageChangeEqual(change, current, change.original)) {
            AxsHomeBackdropGlassTestPackageClearMaskCache(layer, change);
            [changes removeObjectAtIndex:(NSUInteger)index];
            continue;
        }
        (void)AxsHomeBackdropGlassTestPackageWrite(layer, change.key, change.original);
        id restored = AxsHomeBackdropGlassTestPackageRead(layer, change.key);
        if (AxsHomeBackdropGlassTestPackageChangeEqual(change, restored, change.original)) {
            AxsHomeBackdropGlassTestPackageClearMaskCache(layer, change);
            [changes removeObjectAtIndex:(NSUInteger)index];
        } else if (!AxsHomeBackdropGlassTestPackageChangeEqual(change, restored, change.applied)) {
            AxsHomeBackdropGlassTestPackageClearMaskCache(layer, change);
            [changes removeObjectAtIndex:(NSUInteger)index];
        } else {
            complete = NO; // Still owned, keep it for a later retry.
        }
    }
    return complete;
}
static BOOL AxsHomeBackdropGlassTestPackageSet(
        AxsHomeBackdropGlassTestPackageJournal *journal, CALayer *layer, NSString *key, id value) {
    if (!journal || !layer || !key || !value) return NO;
    id before = AxsHomeBackdropGlassTestPackageRead(layer, key);
    if (!before) return NO;
    AxsHomeBackdropGlassTestPackageChange *change = nil;
    for (AxsHomeBackdropGlassTestPackageChange *candidate in journal.changes)
        if (candidate.target == layer && [candidate.key isEqualToString:key]) { change = candidate; break; }
    if (change && change.installed &&
        !AxsHomeBackdropGlassTestPackageChangeEqual(change, before, change.applied)) {
        AxsHomeBackdropGlassTestPackageClearMaskCache(layer, change);
        change.original = before;
        change.applied = before;
        change.installed = NO;
    }
    if (change) change.generation = journal.generation;
    BOOL unchanged = [key isEqualToString:@"contents"] ? before == value :
        AxsHomeBackdropGlassTestPackageEqual(before, value);
    if (unchanged) return YES;
    if (!change) {
        if (journal.changes.count >= 4096) return NO;
        change = [AxsHomeBackdropGlassTestPackageChange new];
        change.target = layer;
        change.key = key;
        change.original = before;
        change.applied = before;
        change.generation = journal.generation;
        [journal.changes addObject:change];
    } else if (!change.installed) {
        change.original = before;
        change.applied = before;
    }
    change.applied = value;
    change.installed = YES;
    (void)AxsHomeBackdropGlassTestPackageWrite(layer, key, value);
    id actual = AxsHomeBackdropGlassTestPackageRead(layer, key);
    if (!actual) return NO;
    change.applied = actual;
    change.installed = !AxsHomeBackdropGlassTestPackageChangeEqual(change, actual, change.original);
    return AxsHomeBackdropGlassTestPackageChangeEqual(change, actual, value);
}
static void AxsHomeBackdropGlassTestPackageTouchContents(
        AxsHomeBackdropGlassTestPackageJournal *journal, CALayer *layer) {
    for (AxsHomeBackdropGlassTestPackageChange *change in journal.changes)
        if (change.target == layer && [change.key isEqualToString:@"contents"]) {
            change.generation = journal.generation;
            return;
        }
}
static BOOL AxsHomeBackdropGlassTestPackageRestoreJournal(
        UIView *host, AxsHomeBackdropGlassTestPackageJournal *journal) {
    if (!journal) return YES;
    BOOL complete = AxsHomeBackdropGlassTestPackageRestoreChanges(journal.changes, NO, 0);
    if (journal.changes.count == 0)
        objc_setAssociatedObject(host, &AxsHomeBackdropGlassTestPackageJournalKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return complete && journal.changes.count == 0;
}
static BOOL AxsHomeBackdropGlassTestPackageMaskToAlpha(
        CALayer *layer, AxsHomeBackdropGlassTestPackageJournal *journal) {
    if (!layer || !journal) return NO;
    @try {
        id contents = layer.contents;
        if (!contents) return NO;
        id cached = objc_getAssociatedObject(layer, AxsHomeBackdropGlassTestPackageMaskCacheKey);
        if (cached && contents == cached) {
            AxsHomeBackdropGlassTestPackageTouchContents(journal, layer);
            return YES;
        }
        CIImage *image = [CIImage imageWithCGImage:(__bridge CGImageRef)contents];
        if (!image) return NO;
        CIFilter *filter = [CIFilter filterWithName:@"CIMaskToAlpha"];
        if (!filter) return NO;
        [filter setValue:image forKey:kCIInputImageKey];
        CIImage *output = filter.outputImage;
        if (!output) return NO;
        dispatch_once(&AxsHomeBackdropGlassTestPackageImageContextOnce, ^{
            AxsHomeBackdropGlassTestPackageImageContext = [CIContext contextWithOptions:nil];
        });
        CIContext *context = AxsHomeBackdropGlassTestPackageImageContext;
        if (!context) return NO;
        CGImageRef rendered = [context createCGImage:output fromRect:output.extent];
        if (!rendered) return NO;
        id retainedImage = (__bridge id)rendered;
        BOOL changed = AxsHomeBackdropGlassTestPackageSet(journal, layer, @"contents", retainedImage);
        if (changed)
            objc_setAssociatedObject(layer, AxsHomeBackdropGlassTestPackageMaskCacheKey,
                                     retainedImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CGImageRelease(rendered);
        return changed;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

static BOOL AxsHomeBackdropGlassTestPackageCleanLayer(
        CALayer *layer, AxsHomeBackdropGlassTestPackageJournal *journal) {
    if (!layer || !journal) return NO;
    @try {
        // Original 0x26b1c leaves a cleared dark background nil on later calls.
        // Keep a still-owned clear seen even though nil no longer decodes as dark;
        // otherwise the unseen-generation sweep restores black every second call.
        for (AxsHomeBackdropGlassTestPackageChange *change in journal.changes) {
            if (change.target == layer && change.installed &&
                [change.key isEqualToString:@"backgroundColor"] &&
                AxsHomeBackdropGlassTestPackageChangeEqual(change,
                    AxsHomeBackdropGlassTestPackageRead(layer, change.key), change.applied))
                change.generation = journal.generation;
        }
        Class backdropLayerClass = NSClassFromString(@"CABackdropLayer");
        CGRect bounds = layer.bounds;
        if ((backdropLayerClass && [layer isKindOfClass:backdropLayerClass]) ||
            CGRectGetWidth(bounds) > 120.0 || CGRectGetHeight(bounds) > 120.0)
            return AxsHomeBackdropGlassTestPackageSet(journal, layer, @"hidden", @YES);
        CGColorRef background = layer.backgroundColor;
        if (background) {
            UIColor *color = [UIColor colorWithCGColor:background];
            CGFloat red = 0.0, green = 0.0, blue = 0.0, alpha = 0.0;
            BOOL decoded = [color getRed:&red green:&green blue:&blue alpha:&alpha];
            if (!decoded) {
                CGFloat white = 0.0;
                decoded = [color getWhite:&white alpha:&alpha];
                if (decoded) red = green = blue = white;
            }
            if (decoded) {
                if (alpha > 0.01 && red < 0.12 && green < 0.12 && blue < 0.12 &&
                    !AxsHomeBackdropGlassTestPackageSet(journal, layer, @"backgroundColor", NSNull.null))
                    return NO;
                BOOL shadeOne = fabs(red + (-0.824)) < 0.08 &&
                    fabs(green + (-0.58)) < 0.08 && fabs(blue + (-0.4639)) < 0.08;
                BOOL shadeTwo = fabs(red + (-0.3683)) < 0.08 &&
                    fabs(green + (-0.5339)) < 0.08 && fabs(blue + (-0.8048)) < 0.08;
                if (alpha > 0.01 && (shadeOne || shadeTwo))
                    return AxsHomeBackdropGlassTestPackageSet(journal, layer, @"hidden", @YES);
            }
        }
        for (CALayer *child in layer.sublayers)
            if (!AxsHomeBackdropGlassTestPackageCleanLayer(child, journal)) return NO;
        return YES;
    } @catch (__unused NSException *exception) {
        /* A malformed/changed private layer tree fails closed and is restored. */
        return NO;
    }
}

static CALayer * _Nullable AxsHomeBackdropGlassTestPackageFindLayer(CALayer *layer, NSString *name) {
    if (!layer || !name) return nil;
    @try {
        if ([layer.name isEqualToString:name]) return layer;
        for (CALayer *child in layer.sublayers) {
            CALayer *found = AxsHomeBackdropGlassTestPackageFindLayer(child, name);
            if (found) return found;
        }
    } @catch (__unused NSException *exception) { }
    return nil;
}
static BOOL AxsHomeBackdropGlassTestPackageMatchesJournal(
        AxsHomeBackdropGlassTestPackageJournal *journal, CALayer *root,
        AxsHomeBackdropGlassTestPackageMode mode, CALayer *torch, CALayer *baked,
        CALayer *lens, CALayer *body) {
    return journal && journal.root == root && journal.mode == mode &&
        (mode != AxsHomeBackdropGlassTestPackageModeCompact ||
         (journal.torch == torch && journal.baked == baked && journal.lens == lens && journal.body == body));
}
static void AxsHomeBackdropGlassTestPackageApplyOnMain(id value, const char *hookName) {
    if (!value || ![NSThread isMainThread]) return;
    if (![value isKindOfClass:UIView.class]) return;
    UIView *host = value;
    if (!AxsHomeBackdropGlassTestPackageHosts)
        AxsHomeBackdropGlassTestPackageHosts = [NSHashTable weakObjectsHashTable];
    [AxsHomeBackdropGlassTestPackageHosts addObject:host];
    AxsHomeBackdropGlassTestPackageJournal *journal =
        objc_getAssociatedObject(host, &AxsHomeBackdropGlassTestPackageJournalKey);
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    CALayer *root = nil;
    AxsHomeBackdropGlassTestPackageMode mode = AxsHomeBackdropGlassTestPackageModeNone;
    CALayer *torch = nil, *baked = nil, *lens = nil, *body = nil;
    @try {
        if (settings.enabled && settings.dynamicIslandEnabled) {
            CALayer *packageLayer = host.layer;
            root = packageLayer.sublayers.firstObject;
            if ([root.name isEqualToString:@"Root Layer"]) {
                CGRect bounds = host.bounds;
                CGFloat width = CGRectGetWidth(bounds), height = CGRectGetHeight(bounds);
                UIView *parent = host.superview;
                UIView *grandparent = parent.superview;
                NSString *ancestorName = NSStringFromClass([grandparent class]);
                if ([ancestorName isEqualToString:@"SBUISystemApertureCAPackageButton"] &&
                    width >= 60.0 && height >= 60.0) {
                    mode = AxsHomeBackdropGlassTestPackageModeButton;
                } else if (!(width <= 20.0) && !(width >= 50.0) &&
                           !(height <= 20.0) && !(height >= 50.0)) {
                    /* Preserve the recovered ordered predicates, including NaN behavior. */
                    torch = AxsHomeBackdropGlassTestPackageFindLayer(root, @"torch");
                    baked = AxsHomeBackdropGlassTestPackageFindLayer(root, @"baked");
                    lens = AxsHomeBackdropGlassTestPackageFindLayer(root, @"lens");
                    body = AxsHomeBackdropGlassTestPackageFindLayer(root, @"body");
                    if (torch && baked && lens && body)
                        mode = AxsHomeBackdropGlassTestPackageModeCompact;
                }
            } else {
                root = nil;
            }
        }
    } @catch (__unused NSException *exception) {
        mode = AxsHomeBackdropGlassTestPackageModeNone;
        root = nil;
    }

    BOOL rootNamed = NO;
    CGFloat hostWidth = 0.0, hostHeight = 0.0;
    BOOL buttonGate = NO, compactGate = NO;
    @try {
        CALayer *firstPackageLayer = host.layer.sublayers.firstObject;
        rootNamed = [firstPackageLayer.name isEqualToString:@"Root Layer"];
        CGRect hostBounds = host.bounds;
        hostWidth = CGRectGetWidth(hostBounds);
        hostHeight = CGRectGetHeight(hostBounds);
        UIView *grandparent = host.superview.superview;
        buttonGate = [NSStringFromClass([grandparent class]) isEqualToString:
            @"SBUISystemApertureCAPackageButton"] && hostWidth >= 60.0 && hostHeight >= 60.0;
        compactGate = !(hostWidth <= 20.0) && !(hostWidth >= 50.0) &&
            !(hostHeight <= 20.0) && !(hostHeight >= 50.0);
    } @catch (__unused NSException *exception) { }
    BOOL featureActive = settings.enabled && settings.dynamicIslandEnabled;
    BOOL diagnosticCandidate = featureActive && host.window != nil &&
        (buttonGate || (rootNamed && compactGate));
    BOOL diagnosticSample = diagnosticCandidate &&
        AxsHomeBackdropGlassTestPackageDiagnosticShouldSample(host);
    if (diagnosticSample)
        AxsHomeBackdropGlassTestPackageDiagnosticSnapshot(host, root, journal, mode,
            hookName, @"pre-clean", featureActive, buttonGate, compactGate, rootNamed);

    if (mode == AxsHomeBackdropGlassTestPackageModeNone ||
        !AxsHomeBackdropGlassTestPackageMatchesJournal(journal, root, mode, torch, baked, lens, body)) {
        if (journal && !AxsHomeBackdropGlassTestPackageRestoreJournal(host, journal)) {
            if (diagnosticSample)
                AxsHomeBackdropGlassTestPackageDiagnosticSnapshot(host, root, journal, mode,
                    hookName, @"abort-restore-failed", featureActive, buttonGate, compactGate, rootNamed);
            return;
        }
        journal = objc_getAssociatedObject(host, &AxsHomeBackdropGlassTestPackageJournalKey);
        if (mode == AxsHomeBackdropGlassTestPackageModeNone || journal) {
            if (diagnosticSample)
                AxsHomeBackdropGlassTestPackageDiagnosticSnapshot(host, root, journal, mode,
                    hookName, mode == AxsHomeBackdropGlassTestPackageModeNone ? @"skip-no-match" : @"skip-pending-journal",
                    featureActive, buttonGate, compactGate, rootNamed);
            return;
        }
        journal = [AxsHomeBackdropGlassTestPackageJournal new];
        journal.host = host;
        journal.root = root;
        journal.torch = torch;
        journal.baked = baked;
        journal.lens = lens;
        journal.body = body;
        journal.mode = mode;
        journal.changes = [NSMutableArray array];
        objc_setAssociatedObject(host, &AxsHomeBackdropGlassTestPackageJournalKey,
                                 journal, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    ++journal.generation;
    BOOL success = YES;
    @try {
        if (mode == AxsHomeBackdropGlassTestPackageModeButton) {
            success = AxsHomeBackdropGlassTestPackageSet(journal, root, @"backgroundColor", NSNull.null);
            for (CALayer *child in root.sublayers) {
                if (!success) break;
                success = AxsHomeBackdropGlassTestPackageCleanLayer(child, journal);
            }
        } else if (mode == AxsHomeBackdropGlassTestPackageModeCompact) {
            success = AxsHomeBackdropGlassTestPackageMaskToAlpha(baked, journal);
            if (success) success = AxsHomeBackdropGlassTestPackageSet(journal, root, @"backgroundColor", NSNull.null);
            if (success) success = AxsHomeBackdropGlassTestPackageSet(journal, torch, @"backgroundColor", NSNull.null);
            if (success) success = AxsHomeBackdropGlassTestPackageSet(journal, baked, @"hidden", @NO);
        }
    } @catch (__unused NSException *exception) {
        success = NO;
    }
    if (success)
        (void)AxsHomeBackdropGlassTestPackageRestoreChanges(journal.changes, YES, journal.generation);
    else
        (void)AxsHomeBackdropGlassTestPackageRestoreJournal(host, journal);
    if (journal.changes.count == 0)
        objc_setAssociatedObject(host, &AxsHomeBackdropGlassTestPackageJournalKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (diagnosticSample)
        AxsHomeBackdropGlassTestPackageDiagnosticSnapshot(host, root, journal, mode,
            hookName, success ? @"post-clean-success" : @"post-clean-failed-rolled-back",
            featureActive, buttonGate, compactGate, rootNamed);
}

static void AxsHomeBackdropGlassTestPackageApplySafely(id host, const char *hookName) {
    if (!host) return;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            AxsHomeBackdropGlassTestPackageApplySafely(host, hookName); // Original route strongly retains the view.
        });
        return;
    }
    AxsHomeBackdropGlassTestPackageApplyOnMain(host, hookName);
}

void AxsHomeBackdropGlassTestRefreshAperturePackageLayers(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            AxsHomeBackdropGlassTestRefreshAperturePackageLayers();
        });
        return;
    }
    for (UIView *host in AxsHomeBackdropGlassTestPackageHosts.allObjects)
        AxsHomeBackdropGlassTestPackageApplyOnMain(host, "preference-refresh");
}

static BOOL AxsHomeBackdropGlassTestPackageInstallOne(
        AxsHomeBackdropGlassTestPackageHookSlot *slot, Class cls) {
    if (!slot || !cls || slot->installed) return slot && slot->installed;
    SEL selector = sel_registerName(slot->selectorName);
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || !AxsHomeBackdropGlassTestPackageSignatureMatches(method, slot->kind)) {
        AxsHomeBackdropGlassTestPackageDiagnosticInstallStatus(
            slot, 0, method ? @"signature-mismatch" : @"method-missing");
        return NO;
    }
    IMP prior = method_getImplementation(method);
    const char *types = method_getTypeEncoding(method);
    if (!prior || !types) {
        AxsHomeBackdropGlassTestPackageDiagnosticInstallStatus(slot, 0, @"missing-implementation-or-encoding");
        return NO;
    }
    slot->selector = selector;
    slot->original = prior;

    IMP replacement = NULL;
    if (slot->kind == AxsHomeBackdropGlassTestPackageHookIntrinsicSize) {
        replacement = imp_implementationWithBlock(^CGSize(__unsafe_unretained id object) {
            CGSize result = ((CGSize (*)(id, SEL))slot->original)(object, slot->selector);
            AxsHomeBackdropGlassTestPackageDiagnosticHookHit(slot, object);
            AxsHomeBackdropGlassTestPackageApplySafely(object, slot->selectorName);
            return result;
        });
    } else if (slot->kind == AxsHomeBackdropGlassTestPackageHookSizeThatFits) {
        replacement = imp_implementationWithBlock(^CGSize(__unsafe_unretained id object, CGSize size) {
            CGSize result = ((CGSize (*)(id, SEL, CGSize))slot->original)(object, slot->selector, size);
            AxsHomeBackdropGlassTestPackageDiagnosticHookHit(slot, object);
            AxsHomeBackdropGlassTestPackageApplySafely(object, slot->selectorName);
            return result;
        });
    } else {
        replacement = imp_implementationWithBlock(^( __unsafe_unretained id object) {
            ((void (*)(id, SEL))slot->original)(object, slot->selector);
            AxsHomeBackdropGlassTestPackageDiagnosticHookHit(slot, object);
            AxsHomeBackdropGlassTestPackageApplySafely(object, slot->selectorName);
        });
    }
    if (!replacement) {
        AxsHomeBackdropGlassTestPackageDiagnosticInstallStatus(slot, 1, @"replacement-creation-failed");
        return NO;
    }
    slot->replacement = replacement;
    IMP replaced = class_replaceMethod(cls, selector, replacement, types);
    if (replaced) slot->original = replaced;
    Method installedMethod = class_getInstanceMethod(cls, selector);
    if (!installedMethod || method_getImplementation(installedMethod) != replacement) {
        imp_removeBlock(replacement);
        slot->replacement = NULL;
        slot->original = NULL;
        slot->selector = NULL;
        AxsHomeBackdropGlassTestPackageDiagnosticInstallStatus(slot, 1, @"replacement-not-observed-after-swap");
        return NO;
    }
    slot->installed = YES;
    AxsHomeBackdropGlassTestPackageDiagnosticInstallStatus(slot, 2, @"verified-implementation");
    return YES;
}

void AxsHomeBackdropGlassTestInstallAperturePackageLayerHooks(void) {
    @autoreleasepool {
        NSString *processName = NSProcessInfo.processInfo.processName;
        if (![processName isEqualToString:@"SpringBoard"]) return;
        Class packageViewClass = objc_getClass("_SBUISystemApertureCAPackageView");
        if (!packageViewClass) {
            if (!AxsHomeBackdropGlassTestPackageDiagnosticMissingClassLogged) {
                AxsHomeBackdropGlassTestPackageDiagnosticMissingClassLogged = YES;
                AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH25-DIAG] INSTALL_WAIT process=SpringBoard reason=CAPackage-class-not-loaded");
            }
            return;
        }
        if (!AxsHomeBackdropGlassTestPackageDiagnosticClassFoundLogged) {
            AxsHomeBackdropGlassTestPackageDiagnosticClassFoundLogged = YES;
            AXS_RH25_DIAGNOSTIC_LOG(@"[AXS-RH25-DIAG] CLASS_FOUND class=_SBUISystemApertureCAPackageView ptr=%p",
                (void *)packageViewClass);
        }
        for (NSUInteger index = 0;
             index < sizeof(AxsHomeBackdropGlassTestPackageHooks) /
                 sizeof(AxsHomeBackdropGlassTestPackageHooks[0]); ++index) {
            (void)AxsHomeBackdropGlassTestPackageInstallOne(
                &AxsHomeBackdropGlassTestPackageHooks[index], packageViewClass);
        }
    }
}
