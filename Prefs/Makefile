TARGET = iphone:clang:16.5:15.0
ARCHS = arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = AxsHomeBackdropGlassTestPrefs
AxsHomeBackdropGlassTestPrefs_FILES = AxsHomeBackdropGlassTestPrefs/AxsHomeBackdropGlassTestRootListController.m AxsHomeBackdropGlassTestPrefs/AxsHomeBackdropGlassTestSliderCell.m
AxsHomeBackdropGlassTestPrefs_CFLAGS = -fobjc-arc -fblocks -I../Headers -IAxsHomeBackdropGlassTestPrefs
AxsHomeBackdropGlassTestPrefs_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics
AxsHomeBackdropGlassTestPrefs_PRIVATE_FRAMEWORKS = Preferences
AxsHomeBackdropGlassTestPrefs_INSTALL_PATH = /Library/PreferenceBundles
AxsHomeBackdropGlassTestPrefs_RESOURCE_DIRS = AxsHomeBackdropGlassTestPrefs/Resources

include $(THEOS_MAKE_PATH)/bundle.mk
