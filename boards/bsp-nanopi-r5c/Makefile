include $(TOPDIR)/rules.mk

PKG_NAME:=bsp-nanopi-r5c
PKG_RELEASE=2
PKG_VERSION:=1.0

PKG_LICENSE:=GPLv2
PKG_LICENSE_FILES:=

PKG_MAINTAINER:=OpenMANET
PKG_BUILD_PARALLEL:=1

include $(INCLUDE_DIR)/package.mk

define Package/bsp-nanopi-r5c
	SECTION:=utils
	CATEGORY:=OpenMANET
	SUBMENU:=Boards
	TITLE:=OpenMANET NanoPi R5C board support package
	DEPENDS:=+bsp-common +bluez-alsa
endef

define Package/bsp-nanopi-r5c/description
This package provides board support for the FriendlyELEC NanoPi R5C with a
Morse Micro MM8108 HaLow radio attached over USB (M.2 Key E card or USB port).
endef

define Build/Compile

endef

define Package/bsp-nanopi-r5c/install
	$(INSTALL_DIR) $(1)/etc/init.d/
	$(INSTALL_BIN) ./files/etc/init.d/* $(1)/etc/init.d/

	$(INSTALL_DIR) $(1)/etc/sysctl.d/
	$(INSTALL_DATA) ./files/etc/sysctl.d/* $(1)/etc/sysctl.d/

	$(INSTALL_DIR) $(1)/etc/uci-defaults/
	$(CP) ./files/uci-defaults/* $(1)/etc/uci-defaults/
endef

$(eval $(call BuildPackage,bsp-nanopi-r5c))
