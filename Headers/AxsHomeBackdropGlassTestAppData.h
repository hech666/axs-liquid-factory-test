#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/* Refresh all currently attached AppData panel glass instances. Main thread only. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestAppDataRefresh(void);
/* Generic UIVisualEffectView panel host; appDataPanel selects the feature gate. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestPanelGlassApplyHost(UIVisualEffectView *host, BOOL appDataPanel);

NS_ASSUME_NONNULL_END