#import <Preferences/PSTableCell.h>
#import <Preferences/PSSpecifier.h>

@protocol AxsIslandFolderLiquidSliderCellHandler <NSObject>
- (double)axs_islandFolderLiquidSliderValueForSpecifier:(PSSpecifier *)specifier;
- (void)axs_islandFolderLiquidSetSliderValue:(double)value specifier:(PSSpecifier *)specifier;
@end

@interface AxsIslandFolderLiquidSliderCell : PSTableCell
@property(nonatomic, weak) id<AxsIslandFolderLiquidSliderCellHandler> handler;
- (void)axs_islandFolderLiquidReloadState;
@end
