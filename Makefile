DEBUG ?= 0
FINALPACKAGE ?= 1
ARCHS = arm64e
TARGET = iphone:clang:16.5:15.0
THEOS_PACKAGE_SCHEME ?= roothide
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AxsHomeBackdropGlassTest AxsHomeBackdropGlassTestUIKit
AxsHomeBackdropGlassTest_FILES = \
    Hooks/AxsHomeBackdropGlassTestHooks.m \
    Sources/AxsHomeBackdropGlassTestPreferences.m \
    Sources/AxsHomeBackdropGlassTestAdditionsConfig.m \
    Sources/AxsHomeBackdropGlassTestNativeOverlay.m \
    Sources/AxsHomeBackdropGlassTestAperture.m \
    Sources/AxsHomeBackdropGlassTestAperturePackageLayers.m \
    Sources/AxsHomeBackdropGlassTestWidget.m \
    Sources/AxsHomeBackdropGlassTestFolder.m \
    Sources/Volume/AxsHomeBackdropGlassTestVolume.m \
    Sources/Volume/AxsHomeBackdropGlassTestVolumeKeyboardRenderer.m \
    Sources/Keyboard/AxsHomeBackdropGlassTestKeyboardGlassView.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeView.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeConfiguration.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m
AxsHomeBackdropGlassTest_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/Native -I./Sources/Keyboard
Sources/Native/AxsHomeBackdropGlassTestNativeView.m_CFLAGS += -fobjc-arc
Sources/Native/AxsHomeBackdropGlassTestNativeConfiguration.m_CFLAGS += -fobjc-arc
Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m_CFLAGS += -fno-objc-arc
AxsHomeBackdropGlassTest_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore
AxsHomeBackdropGlassTest_LIBRARIES = substrate

AxsHomeBackdropGlassTestUIKit_FILES = \
    Sources/AxsHomeBackdropGlassTestUIKitEntry.m \
    Sources/AxsHomeBackdropGlassTestAdditionsConfig.m \
    Sources/Keyboard/AxsHomeBackdropGlassTestKeyboardBackdrop.m \
    Sources/Keyboard/AxsHomeBackdropGlassTestKeyboardGlassView.m \
    Sources/Keyboard/AxsHomeBackdropGlassTestKeyboardHooks.m \
    Sources/TabBar/AxsHomeBackdropGlassTestTabBarHost.m \
    Sources/TabBar/AxsHomeBackdropGlassTestTabBarItems.m \
    Sources/TabBar/AxsHomeBackdropGlassTestTabBarView.m
AxsHomeBackdropGlassTestUIKit_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/Keyboard -I./Sources/TabBar
AxsHomeBackdropGlassTestUIKit_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore
AxsHomeBackdropGlassTestUIKit_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
