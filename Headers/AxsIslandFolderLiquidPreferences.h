#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef struct {
    BOOL enabled;
    BOOL dockEnabled;
    BOOL quickActionsEnabled;
    BOOL bannerEnabled;
    BOOL searchPillEnabled;
    BOOL widgetEnabled;
    BOOL folderEnabled;
    BOOL dynamicIslandEnabled;
    BOOL dynamicIslandGlowEnabled;
    BOOL volumeHUDEnabled;
    CGFloat refractionThickness;
    CGFloat dispersion;
    CGFloat blur;
} AxsIslandFolderLiquidSettings;

FOUNDATION_EXPORT AxsIslandFolderLiquidSettings AxsIslandFolderLiquidCurrentSettings(void);
FOUNDATION_EXPORT void AxsIslandFolderLiquidStartPreferenceObserver(void);

NS_ASSUME_NONNULL_END
