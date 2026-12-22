DEBUG ?= 0
FINALPACKAGE ?= 1
ARCHS = arm64e
TARGET = iphone:clang:16.5:15.0
THEOS_PACKAGE_SCHEME ?= roothide
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = liquideffect liquideffectUIKit liquidassTabBar
liquideffect_FILES = \
    Hooks/AxsHomeBackdropGlassTestHooks.m \
    Sources/AxsHomeBackdropGlassTestPreferences.m \
    Sources/AxsHomeBackdropGlassTestNativeOverlay.m \
    Sources/AxsHomeBackdropGlassTestAperture.m \
    Sources/AxsHomeBackdropGlassTestApertureGainMap.m \
    Sources/AxsHomeBackdropGlassTestApertureGlow.m \
    Sources/AxsHomeBackdropGlassTestAperturePackageLayers.m \
    Sources/AxsHomeBackdropGlassTestWidget.m \
    Sources/AxsHomeBackdropGlassTestWidgetLiquidifyRenderer.m \
    Sources/AxsHomeBackdropGlassTestFolder.m \
    Sources/Volume/AxsHomeBackdropGlassTestRh15Volume.m \
    Sources/Volume/AxsHomeBackdropGlassTestVolumeView.m \
    Sources/Volume/AxsHomeBackdropGlassTestVolumeAnimations.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeView.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeConfiguration.m \
    Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m
liquideffect_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/Native -I./Sources/Volume
# Per-file flags are appended after target flags by Theos. The source has an ARC guard.
Sources/Native/AxsHomeBackdropGlassTestNativeView.m_CFLAGS += -fobjc-arc
Sources/Native/AxsHomeBackdropGlassTestNativeConfiguration.m_CFLAGS += -fobjc-arc
Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m_CFLAGS += -fno-objc-arc
liquideffect_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore
liquideffect_LIBRARIES = substrate

liquideffectUIKit_FILES = \
    Sources/AxsHomeBackdropGlassTestUIKitEntry.m \
    Sources/AxsHomeBackdropGlassTestUIKitPreferences.m \
    Sources/Keyboard/AxsHomeBackdropGlassTestRh15Keyboard.m \
    Sources/Controls/AxsHomeBackdropGlassTestUIKitControls.m \
    Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.m \
    Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeConfiguration.m \
    Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeMesh.m
liquideffectUIKit_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/UIKitNative -I./Sources/Keyboard
Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.m_CFLAGS += -fobjc-arc
Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeConfiguration.m_CFLAGS += -fobjc-arc
Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeMesh.m_CFLAGS += -fno-objc-arc
liquideffectUIKit_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore
liquideffectUIKit_LIBRARIES = substrate

liquidassTabBar_FILES = \
    Sources/LiquidAssTabBar/Hooks/TabBar.x \
    Sources/LiquidAssTabBar/Shared/LGGlassKit.x \
    Sources/LiquidAssTabBar/Shared/LGLiveBackdropView.m \
    Sources/LiquidAssTabBar/Shared/LGSharedSupport.m
liquidassTabBar_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/LiquidAssTabBar/Shared
liquidassTabBar_FRAMEWORKS = UIKit Foundation QuartzCore CoreGraphics CoreText CoreMotion
liquidassTabBar_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
