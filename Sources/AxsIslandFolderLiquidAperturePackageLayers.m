#import "AxsIslandFolderLiquidAperturePackageLayers.h"
#import "AxsIslandFolderLiquidPreferences.h"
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
typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidPackageHookKind) {
    AxsIslandFolderLiquidPackageHookIntrinsicSize,
    AxsIslandFolderLiquidPackageHookSizeThatFits,
    AxsIslandFolderLiquidPackageHookDidMove,
    AxsIslandFolderLiquidPackageHookLayout
};
typedef struct {
    const char *selectorName;
    AxsIslandFolderLiquidPackageHookKind kind;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
} AxsIslandFolderLiquidPackageHookSlot;

#define AXS_PACKAGE_HOOK(name, hookKind) { name, hookKind, NULL, NULL, NULL, NO }
static AxsIslandFolderLiquidPackageHookSlot AxsIslandFolderLiquidPackageHooks[] = {
    AXS_PACKAGE_HOOK("intrinsicContentSize", AxsIslandFolderLiquidPackageHookIntrinsicSize),
    AXS_PACKAGE_HOOK("sizeThatFits:", AxsIslandFolderLiquidPackageHookSizeThatFits),
    AXS_PACKAGE_HOOK("didMoveToWindow", AxsIslandFolderLiquidPackageHookDidMove),
    AXS_PACKAGE_HOOK("layoutSubviews", AxsIslandFolderLiquidPackageHookLayout)
};
#undef AXS_PACKAGE_HOOK

static const char *AxsIslandFolderLiquidPackageUnqualify(const char *type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static BOOL AxsIslandFolderLiquidPackageSignatureMatches(
        Method method, AxsIslandFolderLiquidPackageHookKind kind) {
    if (!method) return NO;
    unsigned int expectedArguments = kind == AxsIslandFolderLiquidPackageHookSizeThatFits ? 3 : 2;
    if (method_getNumberOfArguments(method) != expectedArguments) return NO;
    char returnType[128] = {0}, selfType[32] = {0}, commandType[32] = {0}, argumentType[128] = {0};
    method_getReturnType(method, returnType, sizeof(returnType));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, commandType, sizeof(commandType));
    const char *ret = AxsIslandFolderLiquidPackageUnqualify(returnType);
    const char *self = AxsIslandFolderLiquidPackageUnqualify(selfType);
    const char *command = AxsIslandFolderLiquidPackageUnqualify(commandType);
    if (!ret || !self || !command || self[0] != '@' || command[0] != ':') return NO;
    if (kind == AxsIslandFolderLiquidPackageHookIntrinsicSize) {
        return strcmp(ret, @encode(CGSize)) == 0;
    }
    if (kind == AxsIslandFolderLiquidPackageHookSizeThatFits) {
        method_getArgumentType(method, 2, argumentType, sizeof(argumentType));
        const char *argument = AxsIslandFolderLiquidPackageUnqualify(argumentType);
        return argument && strcmp(ret, @encode(CGSize)) == 0 &&
            strcmp(argument, @encode(CGSize)) == 0;
    }
    return ret[0] == 'v';
}

static const void *AxsIslandFolderLiquidPackageMaskCacheKey =
    &AxsIslandFolderLiquidPackageMaskCacheKey;
static CIContext *AxsIslandFolderLiquidPackageImageContext;
static dispatch_once_t AxsIslandFolderLiquidPackageImageContextOnce;

static char AxsIslandFolderLiquidPackageJournalKey;
static NSHashTable<UIView *> *AxsIslandFolderLiquidPackageHosts;
typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidPackageMode) {
    AxsIslandFolderLiquidPackageModeNone,
    AxsIslandFolderLiquidPackageModeButton,
    AxsIslandFolderLiquidPackageModeCompact
};
@interface AxsIslandFolderLiquidPackageChange : NSObject
@property(nonatomic, strong) CALayer *target;
@property(nonatomic, copy) NSString *key;
@property(nonatomic, strong) id original;
@property(nonatomic, strong) id applied;
@property(nonatomic) BOOL installed;
@property(nonatomic) NSUInteger generation;
@end
@implementation AxsIslandFolderLiquidPackageChange
@end
@interface AxsIslandFolderLiquidPackageJournal : NSObject
@property(nonatomic, weak) UIView *host;
@property(nonatomic, weak) CALayer *root;
@property(nonatomic, weak) CALayer *torch;
@property(nonatomic, weak) CALayer *baked;
@property(nonatomic, weak) CALayer *lens;
@property(nonatomic, weak) CALayer *body;
@property(nonatomic) AxsIslandFolderLiquidPackageMode mode;
@property(nonatomic) NSUInteger generation;
@property(nonatomic, strong) NSMutableArray<AxsIslandFolderLiquidPackageChange *> *changes;
@end
@implementation AxsIslandFolderLiquidPackageJournal
@end

static BOOL AxsIslandFolderLiquidPackageEqual(id a, id b) {
    return a == b || (a && b && [a isEqual:b]);
}
static BOOL AxsIslandFolderLiquidPackageChangeEqual(
        AxsIslandFolderLiquidPackageChange *change, id a, id b) {
    if ([change.key isEqualToString:@"contents"]) return a == b;
    return AxsIslandFolderLiquidPackageEqual(a, b);
}
static id AxsIslandFolderLiquidPackageRead(CALayer *layer, NSString *key) {
    if (!layer || !key) return nil;
    @try {
        if ([key isEqualToString:@"backgroundColor"])
            return layer.backgroundColor ? (__bridge id)layer.backgroundColor : NSNull.null;
        if ([key isEqualToString:@"hidden"]) return @(layer.hidden);
        if ([key isEqualToString:@"contents"]) return layer.contents ?: NSNull.null;
    } @catch (__unused NSException *exception) { }
    return nil;
}
static BOOL AxsIslandFolderLiquidPackageWrite(CALayer *layer, NSString *key, id value) {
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
static void AxsIslandFolderLiquidPackageClearMaskCache(
        CALayer *layer, AxsIslandFolderLiquidPackageChange *change) {
    if (layer && change && [change.key isEqualToString:@"contents"] &&
        objc_getAssociatedObject(layer, AxsIslandFolderLiquidPackageMaskCacheKey) == change.applied)
        objc_setAssociatedObject(layer, AxsIslandFolderLiquidPackageMaskCacheKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
/* Compare-before-restore. A value UIKit/another tweak replaced is relinquished. */
static BOOL AxsIslandFolderLiquidPackageRestoreChanges(
        NSMutableArray<AxsIslandFolderLiquidPackageChange *> *changes,
        BOOL onlyUnseen, NSUInteger generation) {
    BOOL complete = YES;
    for (NSInteger index = (NSInteger)changes.count - 1; index >= 0; --index) {
        AxsIslandFolderLiquidPackageChange *change = changes[(NSUInteger)index];
        if (onlyUnseen && change.generation == generation) continue;
        CALayer *layer = change.target;
        if (!layer) { [changes removeObjectAtIndex:(NSUInteger)index]; continue; }
        id current = AxsIslandFolderLiquidPackageRead(layer, change.key);
        if (!current) { complete = NO; continue; }
        if (!change.installed || !AxsIslandFolderLiquidPackageChangeEqual(change, current, change.applied) ||
            AxsIslandFolderLiquidPackageChangeEqual(change, current, change.original)) {
            AxsIslandFolderLiquidPackageClearMaskCache(layer, change);
            [changes removeObjectAtIndex:(NSUInteger)index];
            continue;
        }
        (void)AxsIslandFolderLiquidPackageWrite(layer, change.key, change.original);
        id restored = AxsIslandFolderLiquidPackageRead(layer, change.key);
        if (AxsIslandFolderLiquidPackageChangeEqual(change, restored, change.original)) {
            AxsIslandFolderLiquidPackageClearMaskCache(layer, change);
            [changes removeObjectAtIndex:(NSUInteger)index];
        } else if (!AxsIslandFolderLiquidPackageChangeEqual(change, restored, change.applied)) {
            AxsIslandFolderLiquidPackageClearMaskCache(layer, change);
            [changes removeObjectAtIndex:(NSUInteger)index];
        } else {
            complete = NO; // Still owned, keep it for a later retry.
        }
    }
    return complete;
}
static BOOL AxsIslandFolderLiquidPackageSet(
        AxsIslandFolderLiquidPackageJournal *journal, CALayer *layer, NSString *key, id value) {
    if (!journal || !layer || !key || !value) return NO;
    id before = AxsIslandFolderLiquidPackageRead(layer, key);
    if (!before) return NO;
    AxsIslandFolderLiquidPackageChange *change = nil;
    for (AxsIslandFolderLiquidPackageChange *candidate in journal.changes)
        if (candidate.target == layer && [candidate.key isEqualToString:key]) { change = candidate; break; }
    if (change && change.installed &&
        !AxsIslandFolderLiquidPackageChangeEqual(change, before, change.applied)) {
        AxsIslandFolderLiquidPackageClearMaskCache(layer, change);
        change.original = before;
        change.applied = before;
        change.installed = NO;
    }
    if (change) change.generation = journal.generation;
    BOOL unchanged = [key isEqualToString:@"contents"] ? before == value :
        AxsIslandFolderLiquidPackageEqual(before, value);
    if (unchanged) return YES;
    if (!change) {
        if (journal.changes.count >= 4096) return NO;
        change = [AxsIslandFolderLiquidPackageChange new];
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
    (void)AxsIslandFolderLiquidPackageWrite(layer, key, value);
    id actual = AxsIslandFolderLiquidPackageRead(layer, key);
    if (!actual) return NO;
    change.applied = actual;
    change.installed = !AxsIslandFolderLiquidPackageChangeEqual(change, actual, change.original);
    return AxsIslandFolderLiquidPackageChangeEqual(change, actual, value);
}
static void AxsIslandFolderLiquidPackageTouchContents(
        AxsIslandFolderLiquidPackageJournal *journal, CALayer *layer) {
    for (AxsIslandFolderLiquidPackageChange *change in journal.changes)
        if (change.target == layer && [change.key isEqualToString:@"contents"]) {
            change.generation = journal.generation;
            return;
        }
}
static BOOL AxsIslandFolderLiquidPackageRestoreJournal(
        UIView *host, AxsIslandFolderLiquidPackageJournal *journal) {
    if (!journal) return YES;
    BOOL complete = AxsIslandFolderLiquidPackageRestoreChanges(journal.changes, NO, 0);
    if (journal.changes.count == 0)
        objc_setAssociatedObject(host, &AxsIslandFolderLiquidPackageJournalKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return complete && journal.changes.count == 0;
}
static BOOL AxsIslandFolderLiquidPackageMaskToAlpha(
        CALayer *layer, AxsIslandFolderLiquidPackageJournal *journal) {
    if (!layer || !journal) return NO;
    @try {
        id contents = layer.contents;
        if (!contents) return NO;
        id cached = objc_getAssociatedObject(layer, AxsIslandFolderLiquidPackageMaskCacheKey);
        if (cached && contents == cached) {
            AxsIslandFolderLiquidPackageTouchContents(journal, layer);
            return YES;
        }
        CIImage *image = [CIImage imageWithCGImage:(__bridge CGImageRef)contents];
        if (!image) return NO;
        CIFilter *filter = [CIFilter filterWithName:@"CIMaskToAlpha"];
        if (!filter) return NO;
        [filter setValue:image forKey:kCIInputImageKey];
        CIImage *output = filter.outputImage;
        if (!output) return NO;
        dispatch_once(&AxsIslandFolderLiquidPackageImageContextOnce, ^{
            AxsIslandFolderLiquidPackageImageContext = [CIContext contextWithOptions:nil];
        });
        CIContext *context = AxsIslandFolderLiquidPackageImageContext;
        if (!context) return NO;
        CGImageRef rendered = [context createCGImage:output fromRect:output.extent];
        if (!rendered) return NO;
        id retainedImage = (__bridge id)rendered;
        BOOL changed = AxsIslandFolderLiquidPackageSet(journal, layer, @"contents", retainedImage);
        if (changed)
            objc_setAssociatedObject(layer, AxsIslandFolderLiquidPackageMaskCacheKey,
                                     retainedImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CGImageRelease(rendered);
        return changed;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

static BOOL AxsIslandFolderLiquidPackageCleanLayer(
        CALayer *layer, AxsIslandFolderLiquidPackageJournal *journal) {
    if (!layer || !journal) return NO;
    @try {
        // Original 0x26b1c leaves a cleared dark background nil on later calls.
        // Keep a still-owned clear seen even though nil no longer decodes as dark;
        // otherwise the unseen-generation sweep restores black every second call.
        for (AxsIslandFolderLiquidPackageChange *change in journal.changes) {
            if (change.target == layer && change.installed &&
                [change.key isEqualToString:@"backgroundColor"] &&
                AxsIslandFolderLiquidPackageChangeEqual(change,
                    AxsIslandFolderLiquidPackageRead(layer, change.key), change.applied))
                change.generation = journal.generation;
        }
        Class backdropLayerClass = NSClassFromString(@"CABackdropLayer");
        CGRect bounds = layer.bounds;
        if ((backdropLayerClass && [layer isKindOfClass:backdropLayerClass]) ||
            CGRectGetWidth(bounds) > 120.0 || CGRectGetHeight(bounds) > 120.0)
            return AxsIslandFolderLiquidPackageSet(journal, layer, @"hidden", @YES);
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
                    !AxsIslandFolderLiquidPackageSet(journal, layer, @"backgroundColor", NSNull.null))
                    return NO;
                BOOL shadeOne = fabs(red + (-0.824)) < 0.08 &&
                    fabs(green + (-0.58)) < 0.08 && fabs(blue + (-0.4639)) < 0.08;
                BOOL shadeTwo = fabs(red + (-0.3683)) < 0.08 &&
                    fabs(green + (-0.5339)) < 0.08 && fabs(blue + (-0.8048)) < 0.08;
                if (alpha > 0.01 && (shadeOne || shadeTwo))
                    return AxsIslandFolderLiquidPackageSet(journal, layer, @"hidden", @YES);
            }
        }
        for (CALayer *child in layer.sublayers)
            if (!AxsIslandFolderLiquidPackageCleanLayer(child, journal)) return NO;
        return YES;
    } @catch (__unused NSException *exception) {
        /* A malformed/changed private layer tree fails closed and is restored. */
        return NO;
    }
}

static CALayer * _Nullable AxsIslandFolderLiquidPackageFindLayer(CALayer *layer, NSString *name) {
    if (!layer || !name) return nil;
    @try {
        if ([layer.name isEqualToString:name]) return layer;
        for (CALayer *child in layer.sublayers) {
            CALayer *found = AxsIslandFolderLiquidPackageFindLayer(child, name);
            if (found) return found;
        }
    } @catch (__unused NSException *exception) { }
    return nil;
}
static BOOL AxsIslandFolderLiquidPackageMatchesJournal(
        AxsIslandFolderLiquidPackageJournal *journal, CALayer *root,
        AxsIslandFolderLiquidPackageMode mode, CALayer *torch, CALayer *baked,
        CALayer *lens, CALayer *body) {
    return journal && journal.root == root && journal.mode == mode &&
        (mode != AxsIslandFolderLiquidPackageModeCompact ||
         (journal.torch == torch && journal.baked == baked && journal.lens == lens && journal.body == body));
}
static void AxsIslandFolderLiquidPackageApplyOnMain(id value, const char *hookName) {
    if (!value || ![NSThread isMainThread]) return;
    if (![value isKindOfClass:UIView.class]) return;
    UIView *host = value;
    if (!AxsIslandFolderLiquidPackageHosts)
        AxsIslandFolderLiquidPackageHosts = [NSHashTable weakObjectsHashTable];
    [AxsIslandFolderLiquidPackageHosts addObject:host];
    AxsIslandFolderLiquidPackageJournal *journal =
        objc_getAssociatedObject(host, &AxsIslandFolderLiquidPackageJournalKey);
    AxsIslandFolderLiquidSettings settings = AxsIslandFolderLiquidCurrentSettings();
    CALayer *root = nil;
    AxsIslandFolderLiquidPackageMode mode = AxsIslandFolderLiquidPackageModeNone;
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
                    mode = AxsIslandFolderLiquidPackageModeButton;
                } else if (!(width <= 20.0) && !(width >= 50.0) &&
                           !(height <= 20.0) && !(height >= 50.0)) {
                    /* Preserve the recovered ordered predicates, including NaN behavior. */
                    torch = AxsIslandFolderLiquidPackageFindLayer(root, @"torch");
                    baked = AxsIslandFolderLiquidPackageFindLayer(root, @"baked");
                    lens = AxsIslandFolderLiquidPackageFindLayer(root, @"lens");
                    body = AxsIslandFolderLiquidPackageFindLayer(root, @"body");
                    if (torch && baked && lens && body)
                        mode = AxsIslandFolderLiquidPackageModeCompact;
                }
            } else {
                root = nil;
            }
        }
    } @catch (__unused NSException *exception) {
        mode = AxsIslandFolderLiquidPackageModeNone;
        root = nil;
    }

    (void)hookName;

    if (mode == AxsIslandFolderLiquidPackageModeNone ||
        !AxsIslandFolderLiquidPackageMatchesJournal(journal, root, mode, torch, baked, lens, body)) {
        if (journal && !AxsIslandFolderLiquidPackageRestoreJournal(host, journal)) {
            return;
        }
        journal = objc_getAssociatedObject(host, &AxsIslandFolderLiquidPackageJournalKey);
        if (mode == AxsIslandFolderLiquidPackageModeNone || journal) {
            return;
        }
        journal = [AxsIslandFolderLiquidPackageJournal new];
        journal.host = host;
        journal.root = root;
        journal.torch = torch;
        journal.baked = baked;
        journal.lens = lens;
        journal.body = body;
        journal.mode = mode;
        journal.changes = [NSMutableArray array];
        objc_setAssociatedObject(host, &AxsIslandFolderLiquidPackageJournalKey,
                                 journal, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    ++journal.generation;
    BOOL success = YES;
    @try {
        if (mode == AxsIslandFolderLiquidPackageModeButton) {
            success = AxsIslandFolderLiquidPackageSet(journal, root, @"backgroundColor", NSNull.null);
            for (CALayer *child in root.sublayers) {
                if (!success) break;
                success = AxsIslandFolderLiquidPackageCleanLayer(child, journal);
            }
        } else if (mode == AxsIslandFolderLiquidPackageModeCompact) {
            success = AxsIslandFolderLiquidPackageMaskToAlpha(baked, journal);
            if (success) success = AxsIslandFolderLiquidPackageSet(journal, root, @"backgroundColor", NSNull.null);
            if (success) success = AxsIslandFolderLiquidPackageSet(journal, torch, @"backgroundColor", NSNull.null);
            if (success) success = AxsIslandFolderLiquidPackageSet(journal, baked, @"hidden", @NO);
        }
    } @catch (__unused NSException *exception) {
        success = NO;
    }
    if (success)
        (void)AxsIslandFolderLiquidPackageRestoreChanges(journal.changes, YES, journal.generation);
    else
        (void)AxsIslandFolderLiquidPackageRestoreJournal(host, journal);
    if (journal.changes.count == 0)
        objc_setAssociatedObject(host, &AxsIslandFolderLiquidPackageJournalKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void AxsIslandFolderLiquidPackageApplySafely(id host, const char *hookName) {
    if (!host) return;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            AxsIslandFolderLiquidPackageApplySafely(host, hookName); // Original route strongly retains the view.
        });
        return;
    }
    AxsIslandFolderLiquidPackageApplyOnMain(host, hookName);
}

void AxsIslandFolderLiquidRefreshAperturePackageLayers(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            AxsIslandFolderLiquidRefreshAperturePackageLayers();
        });
        return;
    }
    for (UIView *host in AxsIslandFolderLiquidPackageHosts.allObjects)
        AxsIslandFolderLiquidPackageApplyOnMain(host, "preference-refresh");
}

static BOOL AxsIslandFolderLiquidPackageInstallOne(
        AxsIslandFolderLiquidPackageHookSlot *slot, Class cls) {
    if (!slot || !cls || slot->installed) return slot && slot->installed;
    SEL selector = sel_registerName(slot->selectorName);
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || !AxsIslandFolderLiquidPackageSignatureMatches(method, slot->kind)) {
        return NO;
    }
    IMP prior = method_getImplementation(method);
    const char *types = method_getTypeEncoding(method);
    if (!prior || !types) {
        return NO;
    }
    slot->selector = selector;
    slot->original = prior;

    IMP replacement = NULL;
    if (slot->kind == AxsIslandFolderLiquidPackageHookIntrinsicSize) {
        replacement = imp_implementationWithBlock(^CGSize(__unsafe_unretained id object) {
            CGSize result = ((CGSize (*)(id, SEL))slot->original)(object, slot->selector);
            AxsIslandFolderLiquidPackageApplySafely(object, slot->selectorName);
            return result;
        });
    } else if (slot->kind == AxsIslandFolderLiquidPackageHookSizeThatFits) {
        replacement = imp_implementationWithBlock(^CGSize(__unsafe_unretained id object, CGSize size) {
            CGSize result = ((CGSize (*)(id, SEL, CGSize))slot->original)(object, slot->selector, size);
            AxsIslandFolderLiquidPackageApplySafely(object, slot->selectorName);
            return result;
        });
    } else {
        replacement = imp_implementationWithBlock(^( __unsafe_unretained id object) {
            ((void (*)(id, SEL))slot->original)(object, slot->selector);
            AxsIslandFolderLiquidPackageApplySafely(object, slot->selectorName);
        });
    }
    if (!replacement) {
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
        return NO;
    }
    slot->installed = YES;
    return YES;
}

void AxsIslandFolderLiquidInstallAperturePackageLayerHooks(void) {
    @autoreleasepool {
        NSString *processName = NSProcessInfo.processInfo.processName;
        if (![processName isEqualToString:@"SpringBoard"]) return;
        Class packageViewClass = objc_getClass("_SBUISystemApertureCAPackageView");
        if (!packageViewClass) return;
        for (NSUInteger index = 0;
             index < sizeof(AxsIslandFolderLiquidPackageHooks) /
                 sizeof(AxsIslandFolderLiquidPackageHooks[0]); ++index) {
            (void)AxsIslandFolderLiquidPackageInstallOne(
                &AxsIslandFolderLiquidPackageHooks[index], packageViewClass);
        }
    }
}
