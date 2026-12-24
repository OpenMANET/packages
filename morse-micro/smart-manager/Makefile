include $(TOPDIR)/rules.mk

PKG_NAME:=smart_manager
PKG_VERSION:=2.3.1
PKG_RELEASE=1

PKG_LICENSE:=BSD-3-Clause

# APK needs a numeric PKG_VERSION. The Morse tag stays in PKG_SOURCE_VERSION
# and names the tarball and build directory.
PKG_SOURCE_VERSION:=mm8108-$(PKG_VERSION)
PKG_SOURCE_SUBDIR:=$(PKG_NAME)-$(PKG_SOURCE_VERSION)
PKG_SOURCE:=$(PKG_SOURCE_SUBDIR).tar.zst
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_SOURCE_SUBDIR)
PKG_SOURCE_URL:=https://github.com/MorseMicro/smart-manager.git
PKG_MIRROR_HASH:=3ccd6faa58a653766f6f18e37be05ffb98717fe4c387e14ffffb71b5f8821791
PKG_SOURCE_PROTO:=git
PATCH_DIR:=./patches/mm81x

PKG_MAINTAINER:=Morse Micro
PKG_BUILD_PARALLEL:=1
PKG_BUILD_DEPENDS:=scons/host

include $(INCLUDE_DIR)/package.mk
include ./scons.mk

define Package/smart_manager
  SECTION:=net
  CATEGORY:=Morse Micro
  SUBMENU:=Features
  TITLE:=Morse Micro HaLow DCS Smart Manager
  DEPENDS:= +kmod-mac80211 +libnl +libpthread +libconfig +hostapd_s1g
  USERID:=network=101:network=101
endef

SCONS_OPTIONS+="MORSE_VERSION=$(PKG_SOURCE_VERSION)"

define Build/Configure
	(cd $(PKG_BUILD_DIR); \
		$(SCONS_VARS) scons $(SCONS_OPTIONS) \
	)
endef

define Package/smart_manager/install
	$(INSTALL_DIR) $(1)/sbin
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_DIR) $(1)/usr/share/smart_manager
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/build/smart_manager $(1)/sbin/
	$(INSTALL_BIN) ./files/etc/init.d/smart_manager $(1)/etc/init.d/
	$(INSTALL_BIN) ./files/etc/uci-defaults/50-smart_manager $(1)/etc/uci-defaults/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/build/modules/dcs/dcs.mmext $(1)/usr/share/smart_manager/
endef

$(eval $(call BuildPackage,smart_manager))
