TARGET := iphone:clang:16.5:15.0
ARCHS ?= arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ArcLauncher
ArcLauncher_FILES = Tweak.x Sources/ALFanWindow.m Sources/ALFanView.m Shared/ALPrefs.m
ArcLauncher_CFLAGS = -fobjc-arc -IShared -ISources -Wno-error -Wno-deprecated-declarations
ArcLauncher_FRAMEWORKS = UIKit QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
