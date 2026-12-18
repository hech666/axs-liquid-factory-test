DEBUG ?= 0
FINALPACKAGE ?= 1
ARCHS = arm64e
TARGET = iphone:clang:16.5:15.0
THEOS_PACKAGE_SCHEME ?= roothide
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AxsIslandFolderLiquid
AxsIslandFolderLiquid_FILES = \
    Hooks/AxsIslandFolderLiquidHooks.m \
    Sources/AxsIslandFolderLiquidPreferences.m \
    Sources/AxsIslandFolderLiquidAperture.m \
    Sources/AxsIslandFolderLiquidApertureGainMap.m \
    Sources/AxsIslandFolderLiquidApertureGlow.m \
    Sources/AxsIslandFolderLiquidAperturePackageLayers.m \
    Sources/AxsIslandFolderLiquidFolder.m \
    Sources/Native/AxsIslandFolderLiquidNativeView.m \
    Sources/Native/AxsIslandFolderLiquidNativeConfiguration.m \
    Sources/Native/AxsIslandFolderLiquidNativeMesh.m
AxsIslandFolderLiquid_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/Native
Sources/Native/AxsIslandFolderLiquidNativeView.m_CFLAGS += -fobjc-arc
Sources/Native/AxsIslandFolderLiquidNativeConfiguration.m_CFLAGS += -fobjc-arc
Sources/Native/AxsIslandFolderLiquidNativeMesh.m_CFLAGS += -fno-objc-arc
AxsIslandFolderLiquid_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore
AxsIslandFolderLiquid_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk
SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
