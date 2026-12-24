#
# Copyright 2026 Gateworks
#
# This is free software, licensed under the 3-Clause BSD License.
# See /LICENSE for more information.
#
include $(TOPDIR)/rules.mk

PKG_NAME:=mm6108-firmware
PKG_RELEASE=1

PKG_VERSION:=2.3.0

PKG_SOURCE_VERSION:=3bb6b9fa41827895f4c6b4ce4f71c80f69d4258f
PKG_SOURCE_URL:=https://github.com/MorseMicro/morse-firmware.git
PKG_SOURCE:=$(PKG_NAME)-$(PKG_SOURCE_VERSION).tar.zst
PKG_MIRROR_HASH:=c8a8b4e43009892e6a378efb7f6d090ccce91d9fca54afcec2e555796ebd9147
PKG_SOURCE_PROTO:=git

PKG_MAINTAINER:=OpenMANET
PKG_BUILD_PARALLEL:=1

RSTRIP:=:

include $(INCLUDE_DIR)/kernel.mk
include $(INCLUDE_DIR)/package.mk

define Package/mm6108-firmware
  CONFLICTS:=mm8108-firmware
  SECTION:=firmware
  CATEGORY:=Firmware
  URL:=$(PKG_SOURCE_URL)
  TITLE:=Morse Micro mm6108 WIFI HaLow firmware
endef

define Build/Compile
endef

define Package/mm6108-firmware/install
	$(INSTALL_DIR) $(1)/lib/firmware/morse
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/firmware/mm6108.bin $(1)/lib/firmware/morse
	# Board-specific BCFs retain their existing package ownership.
endef

$(eval $(call BuildPackage,mm6108-firmware))
