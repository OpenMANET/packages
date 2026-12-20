include $(TOPDIR)/rules.mk

PKG_NAME:=bsp-bcm271x
PKG_RELEASE=23
PKG_VERSION:=1.0

PKG_LICENSE:=GPLv2
PKG_LICENSE_FILES:=

PKG_MAINTAINER:=OpenMANET
PKG_BUILD_PARALLEL:=1

include $(INCLUDE_DIR)/package.mk

define Package/bsp-bcm271x
	SECTION:=utils
	CATEGORY:=OpenMANET
	SUBMENU:=Boards
	TITLE:=OpenMANET BCM271x board support package
	DEPENDS:=+bsp-common +kmod-fs-configfs +usbgadget +gpsd +procps-ng +procps-ng-pkill +libfdt +libgpiod +gpiod-tools \
		+bluez-alsa +rpi-bluez-firmware \
		+PACKAGE_libcamera-utils:libcamera-utils \
		+PACKAGE_mediamtx:mediamtx \
		+PACKAGE_camera-onvif-server:camera-onvif-server
endef

define Package/bsp-bcm271x/description
This package provides board support for the OpenMANET BCM271x board.
endef

define Build/Compile
	$(TARGET_CC) $(TARGET_CPPFLAGS) $(TARGET_CFLAGS) -Wall -Wextra -Werror \
		-o $(PKG_BUILD_DIR)/wm6108-spi-reset $(CURDIR)/src/wm6108-spi-reset.c \
		$(TARGET_LDFLAGS) -lfdt -lgpiod
endef

define Package/bsp-bcm271x/conffiles
/etc/wm6108-spi-reset.conf
endef

define Package/bsp-bcm271x/install
	$(INSTALL_DIR) $(1)/usr/libexec
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/wm6108-spi-reset $(1)/usr/libexec/
	$(INSTALL_BIN) ./files/openmanet-gps-device $(1)/usr/libexec/
	$(INSTALL_DIR) $(1)/etc
	$(INSTALL_DATA) ./files/wm6108-spi-reset.conf $(1)/etc/
	$(INSTALL_DIR) $(1)/etc/init.d/
	$(INSTALL_BIN) $(CURDIR)/files/etc/init.d/* $(1)/etc/init.d/

	$(INSTALL_DIR) $(1)/etc/board.d/
	$(CP) ./files/board.d/* $(1)/etc/board.d/

	$(INSTALL_DIR) $(1)/etc/uci-defaults/
	$(CP) ./files/uci-defaults/* $(1)/etc/uci-defaults/

	$(INSTALL_DIR) $(1)/etc/config/
	$(CP) ./files/etc/config/* $(1)/etc/config/

	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface/
	$(CP) ./files/hotplug.d/iface/* $(1)/etc/hotplug.d/iface/

	$(INSTALL_DIR) $(1)/lib/firmware/morse/
	$(CP) ./files/lib/firmware/morse/* $(1)/lib/firmware/morse/

	$(INSTALL_DIR) $(1)/etc/sysctl.d/
	$(INSTALL_DATA) ./files/etc/sysctl.d/* $(1)/etc/sysctl.d/

	$(INSTALL_DIR) $(1)/usr/share/openmanet/board-defaults/
	$(CP) ./files/board-defaults/* $(1)/usr/share/openmanet/board-defaults/
endef

define Package/bsp-bcm271x/postinst
#!/bin/sh

disable_service() {
	local service="$$1"

	if [ -n "$${IPKG_INSTROOT}" ]; then
		[ -x "$${IPKG_INSTROOT}/etc/init.d/$$service" ] || return 0
		"$${IPKG_INSTROOT}/etc/rc.common" "$${IPKG_INSTROOT}/etc/init.d/$$service" disable >/dev/null 2>&1 || true
		return 0
	fi

	[ -x "/etc/init.d/$$service" ] || return 0
	/etc/init.d/$$service disable >/dev/null 2>&1 || true
	/etc/init.d/$$service stop >/dev/null 2>&1 || true
}

remove_service() {
	local service="$$1"
	local root="$${IPKG_INSTROOT}"
	local init="$${root}/etc/init.d/$$service"

	[ -e "$$init" ] || return 0

	if [ -n "$$root" ]; then
		"$$root/etc/rc.common" "$$init" disable >/dev/null 2>&1 || true
	else
		"$$init" disable >/dev/null 2>&1 || true
		"$$init" stop >/dev/null 2>&1 || true
	fi

	rm -f "$$init"
}

remove_service morsechipreset
disable_service mediamtx
disable_service camera-onvif-server
endef

$(eval $(call BuildPackage,bsp-bcm271x))
