include $(TOPDIR)/rules.mk

PKG_NAME:=mm6108-spi-firmware
PKG_VERSION:=2.0.1
PKG_RELEASE:=1
PKG_MAINTAINER:=OpenMANET
PKG_LICENSE:=LicenseRef-MorseMicro-Firmware

FIRMWARE_FILE:=mm6108-$(PKG_VERSION).bin
FIRMWARE_REVISION:=29fc28b2902ae71648757573caf148152fb31b50
FIRMWARE_URL:=https://raw.githubusercontent.com/MorseMicro/morse-firmware/$(FIRMWARE_REVISION)/firmware
FIRMWARE_LICENSE:=mm6108-$(PKG_VERSION).LICENSE

RSTRIP:=:

include $(INCLUDE_DIR)/package.mk

define Download/mm6108-spi-firmware
  FILE:=$(FIRMWARE_FILE)
  URL_FILE:=mm6108.bin
  URL:=$(FIRMWARE_URL)
  HASH:=db3a23cb9a756243e1081df32bc66195f0e46918140f644f356de8fc90675a75
endef
$(eval $(call Download,mm6108-spi-firmware))

define Download/mm6108-spi-firmware-license
  FILE:=$(FIRMWARE_LICENSE)
  URL_FILE:=LICENSE
  URL:=$(FIRMWARE_URL)
  HASH:=6bdd9bbe92c57c4490a8a9456c5aefc39c0505f16a178683c15226d5189cabc7
endef
$(eval $(call Download,mm6108-spi-firmware-license))

define Package/mm6108-spi-firmware
  SECTION:=firmware
  CATEGORY:=Firmware
  TITLE:=Morse Micro MM6108 SPI firmware for compatibility testing
  URL:=https://github.com/MorseMicro/morse-firmware
  PKGARCH:=all
  CONFLICTS:=mm6108-firmware mm8108-firmware
endef

define Package/mm6108-spi-firmware/description
  MM6108 firmware 2.0.1 for evaluating multicast delivery over SPI with the
  OpenMANET 1.9 host driver.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/mm6108-spi-firmware/install
	$(INSTALL_DIR) $(1)/lib/firmware/morse
	$(INSTALL_DATA) $(DL_DIR)/$(FIRMWARE_FILE) $(1)/lib/firmware/morse/mm6108.bin
	$(INSTALL_DIR) $(1)/usr/share/licenses/$(PKG_NAME)
	$(INSTALL_DATA) $(DL_DIR)/$(FIRMWARE_LICENSE) $(1)/usr/share/licenses/$(PKG_NAME)/LICENSE
endef

$(eval $(call BuildPackage,mm6108-spi-firmware))
