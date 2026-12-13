DEBUG ?= 0
FINALPACKAGE ?= 1
ARCHS = arm64e
TARGET = iphone:clang:16.5:15.0
THEOS_PACKAGE_SCHEME ?= rootless
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AxsHomeBackdropGlassTest
AxsHomeBackdropGlassTest_FILES = $(wildcard Hooks/*.m Sources/*.m Sources/Factory/Core/*.m Sources/Factory/Sources/*.m)
AxsHomeBackdropGlassTest_CFLAGS = -fobjc-arc -fblocks -I./Headers -I./Sources/Factory/include -I./Sources/Factory/Core
AxsHomeBackdropGlassTest_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics QuartzCore Metal MetalKit MetalPerformanceShaders CoreVideo

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
