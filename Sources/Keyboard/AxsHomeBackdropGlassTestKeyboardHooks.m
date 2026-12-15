#import "AxsHomeBackdropGlassTestKeyboardInternal.h"
#import "AxsHomeBackdropGlassTestKeyboard.h"
#import <objc/message.h>
extern void MSHookMessageEx(Class,SEL,IMP,IMP *);
static IMP AxsHomeBackdropGlassTestKeyboard_OrigInputMove;
static IMP AxsHomeBackdropGlassTestKeyboard_OrigInputLayout;
static IMP AxsHomeBackdropGlassTestKeyboard_OrigHostMove;
static IMP AxsHomeBackdropGlassTestKeyboard_OrigHostLayout;
static IMP AxsHomeBackdropGlassTestKeyboard_OrigBackdropMove;
static IMP AxsHomeBackdropGlassTestKeyboard_OrigBackdropLayout;
static IMP AxsHomeBackdropGlassTestKeyboard_OrigRenderDark;
static IMP AxsHomeBackdropGlassTestKeyboard_OrigCandidateArrow;
static BOOL AxsHomeBackdropGlassTestKeyboardObserversInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardInputMoveInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardInputLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardHostMoveInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardHostLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardBackdropMoveInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardBackdropLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardRenderDarkInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardCandidateInstalled;
static BOOL AxsHomeBackdropGlassTestKeyboardIs(UIView *v,NSString *name) {
    for (Class c=v.class;c;c=class_getSuperclass(c)) if ([NSStringFromClass(c) isEqualToString:name]) return YES;
    return NO;
}
static void AxsHomeBackdropGlassTestKeyboardInputMove(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigInputMove)(self,cmd);
    AxsHomeBackdropGlassTestKeyboardObserve(self,AxsHomeBackdropGlassTestKeyboardRoleBackdrop);
}
static void AxsHomeBackdropGlassTestKeyboardInputLayout(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigInputLayout)(self,cmd);
    AxsHomeBackdropGlassTestKeyboardObserve(self,AxsHomeBackdropGlassTestKeyboardRoleBackdrop);
}
static void AxsHomeBackdropGlassTestKeyboardHostMove(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigHostMove)(self,cmd);
    AxsHomeBackdropGlassTestKeyboardObserve(self,AxsHomeBackdropGlassTestKeyboardRoleHost);
}
static void AxsHomeBackdropGlassTestKeyboardHostLayout(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigHostLayout)(self,cmd);
    AxsHomeBackdropGlassTestKeyboardObserve(self,AxsHomeBackdropGlassTestKeyboardRoleHost);
}
static void AxsHomeBackdropGlassTestKeyboardBackdropMove(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigBackdropMove)(self,cmd);
    AxsHomeBackdropGlassTestKeyboardObserve(self,AxsHomeBackdropGlassTestKeyboardRoleStock);
}
static void AxsHomeBackdropGlassTestKeyboardBackdropLayout(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigBackdropLayout)(self,cmd);
    AxsHomeBackdropGlassTestKeyboardObserve(self,AxsHomeBackdropGlassTestKeyboardRoleStock);
}
static BOOL AxsHomeBackdropGlassTestKeyboardRenderDark(id self,SEL cmd) {
    if (AxsHomeBackdropGlassTestAdditionsFeatureEnabled(@"LiquidifyKeyboardForceDarkModeEnabled")) return NO;
    return ((BOOL(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigRenderDark)(self,cmd);
}
static BOOL AxsHomeBackdropGlassTestKeyboardCandidateArrow(id self,SEL cmd) {
    if (AxsHomeBackdropGlassTestKeyboardActive()) return YES;
    return ((BOOL(*)(id,SEL))AxsHomeBackdropGlassTestKeyboard_OrigCandidateArrow)(self,cmd);
}
static BOOL AxsHomeBackdropGlassTestKeyboardInstallClass(NSString *name,SEL sel,IMP imp,IMP *orig,BOOL *installed) {
    if (*installed) return YES;
    Class cls=objc_getClass(name.UTF8String); if (!cls) return NO;
    Method method=class_getInstanceMethod(cls,sel); if (!method) return NO;
    MSHookMessageEx(cls,sel,imp,orig);
    *installed=*orig!=NULL;
    return *installed;
}
static void AxsHomeBackdropGlassTestKeyboardScan(UIView *view,NSUInteger depth) {
    if (!view || !depth || [NSStringFromClass(view.class) hasPrefix:@"AxsHomeBackdropGlassTestKeyboard"]) return;
    if (AxsHomeBackdropGlassTestKeyboardIs(view,@"UIKBInputBackdropView"))
        AxsHomeBackdropGlassTestKeyboardObserve(view,AxsHomeBackdropGlassTestKeyboardRoleBackdrop);
    else if (AxsHomeBackdropGlassTestKeyboardIs(view,@"UIInputSetHostView"))
        AxsHomeBackdropGlassTestKeyboardObserve(view,AxsHomeBackdropGlassTestKeyboardRoleHost);
    else if (AxsHomeBackdropGlassTestKeyboardIs(view,@"UIKBBackdropView"))
        AxsHomeBackdropGlassTestKeyboardObserve(view,AxsHomeBackdropGlassTestKeyboardRoleStock);
    for (UIView *child in view.subviews.copy) AxsHomeBackdropGlassTestKeyboardScan(child,depth-1);
}
static void AxsHomeBackdropGlassTestKeyboardScanWindows(void) {
    UIApplication *app=UIApplication.sharedApplication;
    for (UIScene *scene in app.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows)
            AxsHomeBackdropGlassTestKeyboardScan(window,32);
    }
}
static void AxsHomeBackdropGlassTestKeyboardTryInstallHooks(void) {
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIKBInputBackdropView",@selector(didMoveToSuperview),(IMP)AxsHomeBackdropGlassTestKeyboardInputMove,&AxsHomeBackdropGlassTestKeyboard_OrigInputMove,&AxsHomeBackdropGlassTestKeyboardInputMoveInstalled);
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIKBInputBackdropView",@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestKeyboardInputLayout,&AxsHomeBackdropGlassTestKeyboard_OrigInputLayout,&AxsHomeBackdropGlassTestKeyboardInputLayoutInstalled);
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIInputSetHostView",@selector(didMoveToSuperview),(IMP)AxsHomeBackdropGlassTestKeyboardHostMove,&AxsHomeBackdropGlassTestKeyboard_OrigHostMove,&AxsHomeBackdropGlassTestKeyboardHostMoveInstalled);
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIInputSetHostView",@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestKeyboardHostLayout,&AxsHomeBackdropGlassTestKeyboard_OrigHostLayout,&AxsHomeBackdropGlassTestKeyboardHostLayoutInstalled);
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIKBBackdropView",@selector(didMoveToSuperview),(IMP)AxsHomeBackdropGlassTestKeyboardBackdropMove,&AxsHomeBackdropGlassTestKeyboard_OrigBackdropMove,&AxsHomeBackdropGlassTestKeyboardBackdropMoveInstalled);
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIKBBackdropView",@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestKeyboardBackdropLayout,&AxsHomeBackdropGlassTestKeyboard_OrigBackdropLayout,&AxsHomeBackdropGlassTestKeyboardBackdropLayoutInstalled);
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIKBRenderConfig",@selector(lightKeyboard),(IMP)AxsHomeBackdropGlassTestKeyboardRenderDark,&AxsHomeBackdropGlassTestKeyboard_OrigRenderDark,&AxsHomeBackdropGlassTestKeyboardRenderDarkInstalled);
    AxsHomeBackdropGlassTestKeyboardInstallClass(@"UIKeyboardCandidateViewStyle",@selector(arrowButtonBackgroundHidden),(IMP)AxsHomeBackdropGlassTestKeyboardCandidateArrow,&AxsHomeBackdropGlassTestKeyboard_OrigCandidateArrow,&AxsHomeBackdropGlassTestKeyboardCandidateInstalled);
}
static void AxsHomeBackdropGlassTestKeyboardInstallMain(void) {
    AxsHomeBackdropGlassTestAdditionsStartPreferences();
    AxsHomeBackdropGlassTestKeyboardTryInstallHooks();
    if (AxsHomeBackdropGlassTestKeyboardObserversInstalled) return;
    AxsHomeBackdropGlassTestKeyboardObserversInstalled=YES;
    NSNotificationCenter *center=NSNotificationCenter.defaultCenter;
    [center addObserverForName:AxsHomeBackdropGlassTestAdditionsPreferencesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n){ AxsHomeBackdropGlassTestKeyboardTryInstallHooks(); AxsHomeBackdropGlassTestKeyboardRefresh(); }];
    [center addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n){ AxsHomeBackdropGlassTestKeyboardRefresh(); }];
    [center addObserverForName:UIApplicationDidFinishLaunchingNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n){ AxsHomeBackdropGlassTestKeyboardTryInstallHooks(); AxsHomeBackdropGlassTestKeyboardScanWindows(); }];
    [center addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n){ dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestKeyboardTryInstallHooks(); AxsHomeBackdropGlassTestKeyboardScanWindows(); }); }];
    dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestKeyboardScanWindows(); });
}
void AxsHomeBackdropGlassTestKeyboardInstall(void) {
    if (NSThread.isMainThread) AxsHomeBackdropGlassTestKeyboardInstallMain();
    else dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestKeyboardInstallMain(); });
}
