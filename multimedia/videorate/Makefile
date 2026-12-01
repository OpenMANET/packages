include $(TOPDIR)/rules.mk

PKG_NAME:=videorate
PKG_VERSION:=0.1.1
PKG_RELEASE:=2

PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION).tar.gz
PKG_SOURCE_URL:=https://github.com/OpenMANET/videorate/releases/download/v$(PKG_VERSION)/
PKG_HASH:=2b15bff2766f8a5c5fd049b38ad8a07d9b0b9cd75c77b3b5b05c98af8ffd3fb2
PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE
PKG_BUILD_DEPENDS:=golang/host
PKG_BUILD_PARALLEL:=1

GO_PKG:=github.com/OpenMANET/videorate
GO_PKG_BUILD_PKG:=$(GO_PKG)
GO_PKG_LDFLAGS_X:=main.version=$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk
include ../../lang/golang/golang-package.mk

define Package/videorate
  SECTION:=multimedia
  CATEGORY:=Multimedia
  TITLE:=Adaptive video bitrate for wireless links
  URL:=https://github.com/OpenMANET/videorate
  DEPENDS:=$(GO_ARCH_DEPENDS) +iw +ip +batctl-full
endef

define Package/videorate/description
  Adjust a live encoder's bitrate using Linux wireless station counters and
  viewer delay. Automatic mesh routing uses batctl, ip, and iw.
endef

$(eval $(call GoBinPackage,videorate))
$(eval $(call BuildPackage,videorate))
