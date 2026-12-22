include $(TOPDIR)/rules.mk

PKG_NAME:=bsp-common
PKG_RELEASE=11
PKG_VERSION:=1.0

PKG_LICENSE:=GPLv2
PKG_LICENSE_FILES:=

PKG_MAINTAINER:=OpenMANET
PKG_BUILD_PARALLEL:=1

include $(INCLUDE_DIR)/package.mk

define Package/bsp-common
	SECTION:=utils
	CATEGORY:=OpenMANET
	SUBMENU:=Boards
	TITLE:=OpenMANET common board support package
endef

define Package/bsp-common/description
This package provides common board support files for OpenMANET boards.
endef

define Build/Compile

endef

define Package/bsp-common/install
	$(INSTALL_DIR) $(1)/usr/libexec/
	$(INSTALL_BIN) ./files/openmanet-board-defaults $(1)/usr/libexec/

	$(INSTALL_DIR) $(1)/lib/preinit/
	$(INSTALL_DATA) ./files/preinit/* $(1)/lib/preinit/

	$(INSTALL_DIR) $(1)/etc/uci-defaults/
	$(CP) ./files/uci-defaults/* $(1)/etc/uci-defaults/

	$(INSTALL_DIR) $(1)/etc/hotplug.d/usb/
	$(INSTALL_DATA) ./files/hotplug.d/usb/* $(1)/etc/hotplug.d/usb/

	$(INSTALL_DIR) $(1)/etc/apk/keys/
	$(INSTALL_DATA) ./files/apk/keys/openmanet-packages.pem $(1)/etc/apk/keys/
endef

$(eval $(call BuildPackage,bsp-common))
