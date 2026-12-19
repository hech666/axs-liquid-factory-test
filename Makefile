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
    Sources/AxsHomeBackdropGlassTestNativeOverlay.m \
    Sources/AxsHomeBackdropGlassTestAperture.m \
    Sources/AxsHomeBackdropGlassTestApertureGainMap.m \
    Sources/AxsHomeBackdropGlassTestApertureGlow.m \
    Sources/AxsHomeBackdropGlassTestAperturePackageLayers.m \
    Sources/AxsHomeBackdropGlassTestWidget.m \
    Sources/AxsHomeBackdropGlassTestFolder.m \
    Sources/Volume/AxsHomeBackdropGlassTestRh15Volume.m \
    Sources/Volume/AxsHomeBackdropGlassTestVolumeView.m \
    Sources/Volume/AxsHomeBackdropGlassTestVolumeAnimations.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeView.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeConfiguration.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m
AxsHomeBackdropGlassTest_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/Native -I./Sources/Volume
# Per-file flags are appended after target flags by Theos. The source has an ARC guard.
Sources/Native/AxsHomeBackdropGlassTestNativeView.m_CFLAGS += -fobjc-arc
Sources/Native/AxsHomeBackdropGlassTestNativeConfiguration.m_CFLAGS += -fobjc-arc
Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m_CFLAGS += -fno-objc-arc
AxsHomeBackdropGlassTest_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore
AxsHomeBackdropGlassTest_LIBRARIES = substrate

AxsHomeBackdropGlassTestUIKit_FILES = \
    Sources/AxsHomeBackdropGlassTestUIKitEntry.m \
    Sources/AxsHomeBackdropGlassTestUIKitPreferences.m \
    Sources/Keyboard/AxsHomeBackdropGlassTestRh15Keyboard.m \
    Sources/TabBar/AxsHomeBackdropGlassTestRh15TabBar.m \
    Sources/TabBar/AxsHomeBackdropGlassTestRh23TabBarItems.m \
    Sources/TabBar/AxsHomeBackdropGlassTestRh23TabBarView.m \
    Sources/TabBar/AxsHomeBackdropGlassTestLiquidifyMetalLibrary.m \
    Sources/TabBar/AxsHomeBackdropGlassTestLiquidifyLegacyRecipePacker.m \
    Sources/TabBar/AxsHomeBackdropGlassTestLiquidifyBaseCanvas.m \
    Sources/TabBar/AxsHomeBackdropGlassTestLiquidifyCaptureSurface.m \
    Sources/Controls/AxsHomeBackdropGlassTestUIKitControls.m \
    Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.m \
    Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeConfiguration.m \
    Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeMesh.m
AxsHomeBackdropGlassTestUIKit_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/UIKitNative -I./Sources/Keyboard -I./Sources/TabBar
Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.m_CFLAGS += -fobjc-arc
Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeConfiguration.m_CFLAGS += -fobjc-arc
Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeMesh.m_CFLAGS += -fno-objc-arc
AxsHomeBackdropGlassTestUIKit_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore Metal MetalKit CoreVideo
AxsHomeBackdropGlassTestUIKit_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
