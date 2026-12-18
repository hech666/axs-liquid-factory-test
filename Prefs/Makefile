TARGET = iphone:clang:16.5:15.0
ARCHS = arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = AxsIslandFolderLiquidPrefs
AxsIslandFolderLiquidPrefs_FILES = AxsIslandFolderLiquidPrefs/AxsIslandFolderLiquidRootListController.m AxsIslandFolderLiquidPrefs/AxsIslandFolderLiquidSliderCell.m
AxsIslandFolderLiquidPrefs_CFLAGS = -fobjc-arc -fblocks -I../Headers -IAxsIslandFolderLiquidPrefs
AxsIslandFolderLiquidPrefs_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics
AxsIslandFolderLiquidPrefs_PRIVATE_FRAMEWORKS = Preferences
AxsIslandFolderLiquidPrefs_INSTALL_PATH = /Library/PreferenceBundles
AxsIslandFolderLiquidPrefs_RESOURCE_DIRS = AxsIslandFolderLiquidPrefs/Resources

include $(THEOS_MAKE_PATH)/bundle.mk
