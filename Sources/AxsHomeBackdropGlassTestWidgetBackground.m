#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);
#include <string.h>

/*
 * Self-contained equivalent of the supplied RemoveWidgetBackground 1.7
 * renderer-side route.  The reference tweak proves that widget background
 * geometry is produced in chronod, not only in SpringBoard:
 *
 *   UIWindow initWithWindowScene: -> per-window hide marker
 *   UIHostingView layoutSubviews -> clear hosting background
 *   RBLayer display -> per-thread render marker
 *   RBShape setRect: -> preserve the first large rect, zero later large rects
 *
 * This file is deliberately separate from the ordinary SpringBoard widget
 * controller journal.  It is installed by the same dylib in SpringBoard and
 * chronod, and is gated by the plugin's own shared preferences.
 */

static NSString * const AxsWidgetBackgroundDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const AxsWidgetBackgroundPreferenceChangedName =
    @"com.axs.home-backdrop-glass-test.preferences-changed";
static NSString * const AxsWidgetBackgroundHideKey = @"rwb_shouldHideBackground";
static NSString * const AxsWidgetBackgroundDidSkipKey = @"rwb_didSkipFirst";
static const CGFloat AxsWidgetBackgroundMaxWidth = 150.0;
static const CGFloat AxsWidgetBackgroundMaxHeight = 150.0;

static char AxsWidgetBackgroundOriginalColorKey;
static char AxsWidgetBackgroundOriginalColorRecordedKey;
static char AxsWidgetBackgroundWindowMarkerKey;
static BOOL AxsWidgetBackgroundInstalledWindow;
static BOOL AxsWidgetBackgroundInstalledHosting;
static BOOL AxsWidgetBackgroundInstalledLayer;
static BOOL AxsWidgetBackgroundInstalledShape;
static IMP AxsWidgetBackgroundOriginalWindowInit;
static IMP AxsWidgetBackgroundOriginalHostingLayout;
static IMP AxsWidgetBackgroundOriginalLayerDisplay;
static IMP AxsWidgetBackgroundOriginalShapeSetRect;

static BOOL AxsWidgetBackgroundEnabled(void) {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsWidgetBackgroundDomain];
    [defaults synchronize];
    NSDictionary *snapshot = [defaults persistentDomainForName:AxsWidgetBackgroundDomain] ?: @{};
    id enabled = snapshot[@"enabled"];
    id widgets = snapshot[@"widgetEnabled"];
    return (!enabled || [enabled boolValue]) && widgets && [widgets boolValue];
}

static BOOL AxsWidgetBackgroundIsWidgetScene(UIScene *scene) {
    if (!scene) return NO;
    Class cls = object_getClass(scene);
    BOOL sceneMatch = NO;
    for (Class c = cls; c; c = class_getSuperclass(c)) {
        NSString *name = NSStringFromClass(c);
        if ([name isEqualToString:@"CHUISAvocadoWindowScene"] ||
            [name isEqualToString:@"CHUISWidgetScene"] ||
            [name isEqualToString:@"CHUISWidgetWindowScene"]) {
            sceneMatch = YES;
            break;
        }
    }
    if (!sceneMatch) return NO;
    /* The reference route also requires a real widget scene payload. Avoid
     * touching a scene-shaped window that has no widget extension identity. */
    @try {
        id widget = [scene valueForKey:@"widget"];
        id bundleID = [widget valueForKey:@"extensionBundleIdentifier"];
        return [bundleID isKindOfClass:NSString.class] && [bundleID length] != 0;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

@interface UIWindow (AxsWidgetBackgroundReference)
- (id)rwb_shouldHideBackground;
- (void)setRwb_shouldHideBackground:(id)value;
@end

static id AxsWidgetBackgroundGetter(UIWindow *window, SEL _cmd) {
    (void)_cmd;
    return objc_getAssociatedObject(window, &AxsWidgetBackgroundWindowMarkerKey);
}

static void AxsWidgetBackgroundSetter(UIWindow *window, SEL _cmd, id value) {
    (void)_cmd;
    objc_setAssociatedObject(window, &AxsWidgetBackgroundWindowMarkerKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL AxsWidgetBackgroundWindowMarked(UIWindow *window) {
    id value = nil;
    @try { value = [window rwb_shouldHideBackground]; }
    @catch (__unused NSException *exception) { return NO; }
    return [value respondsToSelector:@selector(boolValue)] && [value boolValue];
}

static void AxsWidgetBackgroundSetWindowMarked(UIWindow *window, BOOL marked) {
    if (!window) return;
    @try { [window setRwb_shouldHideBackground:@(marked)]; }
    @catch (__unused NSException *exception) { }
}

static void AxsWidgetBackgroundWalk(UIView *view, BOOL restore) {
    if (!view) return;
    NSString *name = NSStringFromClass(object_getClass(view));
    if ([name rangeOfString:@"UIHostingView"].location != NSNotFound) {
        if (restore) {
            id recorded = objc_getAssociatedObject(view, &AxsWidgetBackgroundOriginalColorKey);
            NSNumber *has = objc_getAssociatedObject(view, &AxsWidgetBackgroundOriginalColorRecordedKey);
            if (has.boolValue && [view.backgroundColor isEqual:UIColor.clearColor]) {
                UIColor *original = recorded == [NSNull null] ? nil : recorded;
                view.backgroundColor = original;
            }
            objc_setAssociatedObject(view, &AxsWidgetBackgroundOriginalColorKey, nil,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(view, &AxsWidgetBackgroundOriginalColorRecordedKey, nil,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        } else if (!objc_getAssociatedObject(view, &AxsWidgetBackgroundOriginalColorRecordedKey)) {
            objc_setAssociatedObject(view, &AxsWidgetBackgroundOriginalColorKey,
                                     view.backgroundColor ?: (id)[NSNull null],
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(view, &AxsWidgetBackgroundOriginalColorRecordedKey, @YES,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    for (UIView *child in view.subviews.copy) AxsWidgetBackgroundWalk(child, restore);
}

static void AxsWidgetBackgroundRefreshWindows(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsWidgetBackgroundRefreshWindows(); });
        return;
    }
    BOOL enabled = AxsWidgetBackgroundEnabled();
    UIApplication *application = UIApplication.sharedApplication;
    for (UIScene *scene in application.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (!AxsWidgetBackgroundIsWidgetScene(window.windowScene)) continue;
            AxsWidgetBackgroundSetWindowMarked(window, enabled);
            AxsWidgetBackgroundWalk(window, !enabled);
            if (!enabled) {
                [window.layer setNeedsDisplay];
                [window setNeedsLayout];
            }
        }
    }
}

static BOOL AxsWidgetBackgroundHostingObject(id object) {
    if (!object) return NO;
    Class hosting = objc_getClass("UIHostingView");
    if (hosting && [object isKindOfClass:hosting]) return YES;
    return [NSStringFromClass(object_getClass(object)) rangeOfString:@"UIHostingView"].location != NSNotFound;
}

static BOOL AxsWidgetBackgroundHostingView(UIView *view) {
    if (!view || !AxsWidgetBackgroundEnabled()) return NO;
    UIWindow *window = view.window;
    return window && AxsWidgetBackgroundWindowMarked(window) &&
        AxsWidgetBackgroundHostingObject(view);
}

static UIWindow *AxsWidgetBackgroundWindowInit(UIWindow *self, SEL _cmd, UIScene *scene) {
    UIWindow *result = ((UIWindow *(*)(id, SEL, UIScene *))AxsWidgetBackgroundOriginalWindowInit)
        (self, _cmd, scene);
    if (result && AxsWidgetBackgroundIsWidgetScene(scene))
        AxsWidgetBackgroundSetWindowMarked(result, AxsWidgetBackgroundEnabled());
    return result;
}

static void AxsWidgetBackgroundHostingLayout(UIView *self, SEL _cmd) {
    ((void (*)(id, SEL))AxsWidgetBackgroundOriginalHostingLayout)(self, _cmd);
    if (!AxsWidgetBackgroundHostingView(self)) return;
    if (!objc_getAssociatedObject(self, &AxsWidgetBackgroundOriginalColorRecordedKey)) {
        objc_setAssociatedObject(self, &AxsWidgetBackgroundOriginalColorKey,
                                 self.backgroundColor ?: (id)[NSNull null],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &AxsWidgetBackgroundOriginalColorRecordedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    self.backgroundColor = UIColor.clearColor;
}

static void AxsWidgetBackgroundLayerDisplay(CALayer *self, SEL _cmd) {
    id delegate = self.delegate;
    UIWindow *window = AxsWidgetBackgroundHostingObject(delegate) ? ((UIView *)delegate).window : nil;
    if (!window || !AxsWidgetBackgroundWindowMarked(window)) {
        ((void (*)(id, SEL))AxsWidgetBackgroundOriginalLayerDisplay)(self, _cmd);
        return;
    }
    NSMutableDictionary *threadDictionary = NSThread.currentThread.threadDictionary;
    threadDictionary[AxsWidgetBackgroundHideKey] = @YES;
    [threadDictionary removeObjectForKey:AxsWidgetBackgroundDidSkipKey];
    @try {
        ((void (*)(id, SEL))AxsWidgetBackgroundOriginalLayerDisplay)(self, _cmd);
    } @finally {
        [threadDictionary removeObjectForKey:AxsWidgetBackgroundHideKey];
        [threadDictionary removeObjectForKey:AxsWidgetBackgroundDidSkipKey];
    }
}

static BOOL AxsWidgetBackgroundKeepFirstLargeShape(void) {
    return NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 16;
}

static void AxsWidgetBackgroundShapeSetRect(id self, SEL _cmd, CGRect rect) {
    NSMutableDictionary *threadDictionary = NSThread.currentThread.threadDictionary;
    if (![threadDictionary[AxsWidgetBackgroundHideKey] boolValue] ||
        rect.size.width <= AxsWidgetBackgroundMaxWidth ||
        rect.size.height <= AxsWidgetBackgroundMaxHeight) {
        ((void (*)(id, SEL, CGRect))AxsWidgetBackgroundOriginalShapeSetRect)(self, _cmd, rect);
        return;
    }
    if (AxsWidgetBackgroundKeepFirstLargeShape() &&
        ![threadDictionary[AxsWidgetBackgroundDidSkipKey] boolValue]) {
        threadDictionary[AxsWidgetBackgroundDidSkipKey] = @YES;
        ((void (*)(id, SEL, CGRect))AxsWidgetBackgroundOriginalShapeSetRect)(self, _cmd, rect);
    } else {
        ((void (*)(id, SEL, CGRect))AxsWidgetBackgroundOriginalShapeSetRect)(self, _cmd, CGRectZero);
    }
}

static void AxsWidgetBackgroundInstall(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsWidgetBackgroundInstall(); });
        return;
    }
    Class windowClass = objc_getClass("UIWindow");
    if (windowClass && !AxsWidgetBackgroundInstalledWindow) {
        class_addMethod(windowClass, @selector(rwb_shouldHideBackground),
                        (IMP)AxsWidgetBackgroundGetter, "@:");
        class_addMethod(windowClass, @selector(setRwb_shouldHideBackground:),
                        (IMP)AxsWidgetBackgroundSetter, "v@:@");
        Method method = class_getInstanceMethod(windowClass, @selector(initWithWindowScene:));
        if (method) {
            MSHookMessageEx(windowClass, @selector(initWithWindowScene:),
                            (IMP)AxsWidgetBackgroundWindowInit, &AxsWidgetBackgroundOriginalWindowInit);
            AxsWidgetBackgroundInstalledWindow = AxsWidgetBackgroundOriginalWindowInit != NULL;
        }
    }
    Class hosting = objc_getClass("UIView");
    if (hosting && !AxsWidgetBackgroundInstalledHosting) {
        Method method = class_getInstanceMethod(hosting, @selector(layoutSubviews));
        if (method) {
            MSHookMessageEx(hosting, @selector(layoutSubviews),
                            (IMP)AxsWidgetBackgroundHostingLayout, &AxsWidgetBackgroundOriginalHostingLayout);
            AxsWidgetBackgroundInstalledHosting = AxsWidgetBackgroundOriginalHostingLayout != NULL;
        }
    }
    Class layer = objc_getClass("RBLayer");
    if (layer && !AxsWidgetBackgroundInstalledLayer) {
        Method method = class_getInstanceMethod(layer, @selector(display));
        if (method) {
            MSHookMessageEx(layer, @selector(display), (IMP)AxsWidgetBackgroundLayerDisplay,
                            &AxsWidgetBackgroundOriginalLayerDisplay);
            AxsWidgetBackgroundInstalledLayer = AxsWidgetBackgroundOriginalLayerDisplay != NULL;
        }
    }
    Class shape = objc_getClass("RBShape");
    if (shape && !AxsWidgetBackgroundInstalledShape) {
        Method method = class_getInstanceMethod(shape, @selector(setRect:));
        if (method) {
            MSHookMessageEx(shape, @selector(setRect:), (IMP)AxsWidgetBackgroundShapeSetRect,
                            &AxsWidgetBackgroundOriginalShapeSetRect);
            AxsWidgetBackgroundInstalledShape = AxsWidgetBackgroundOriginalShapeSetRect != NULL;
        }
    }
    AxsWidgetBackgroundRefreshWindows();
}

static void AxsWidgetBackgroundPreferenceChanged(CFNotificationCenterRef center, void *observer,
                                                  CFStringRef name, const void *object,
                                                  CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)name; (void)object; (void)userInfo;
    dispatch_async(dispatch_get_main_queue(), ^{ AxsWidgetBackgroundRefreshWindows(); });
}

__attribute__((constructor)) static void AxsWidgetBackgroundInitialize(void) {
    @autoreleasepool {
        NSString *bundle = NSBundle.mainBundle.bundleIdentifier;
        if (![bundle isEqualToString:@"com.apple.springboard"] &&
            ![bundle isEqualToString:@"com.apple.chronod"]) return;
        Class windowClass = objc_getClass("UIWindow");
        if (windowClass) {
            class_addMethod(windowClass, @selector(rwb_shouldHideBackground),
                            (IMP)AxsWidgetBackgroundGetter, "@:");
            class_addMethod(windowClass, @selector(setRwb_shouldHideBackground:),
                            (IMP)AxsWidgetBackgroundSetter, "v@:@");
        }
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
            AxsWidgetBackgroundPreferenceChanged,
            (__bridge CFStringRef)AxsWidgetBackgroundPreferenceChangedName, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
        dispatch_async(dispatch_get_main_queue(), ^{
            AxsWidgetBackgroundInstall();
            [[NSNotificationCenter defaultCenter] addObserverForName:NSBundleDidLoadNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    AxsWidgetBackgroundInstall();
                }];
        });
    }
}
