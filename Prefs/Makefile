TARGET := iphone:clang:16.5:15.0
ARCHS ?= arm64 arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = ArcLauncherPrefs
ArcLauncherPrefs_FILES = ALListController.m ALRootListController.m ALAppPickerController.m ../Shared/ALPrefs.m
ArcLauncherPrefs_INSTALL_PATH = /Library/PreferenceBundles
ArcLauncherPrefs_FRAMEWORKS = UIKit
ArcLauncherPrefs_PRIVATE_FRAMEWORKS = Preferences
ArcLauncherPrefs_CFLAGS = -fobjc-arc -I../Shared -Wno-error -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/bundle.mk
