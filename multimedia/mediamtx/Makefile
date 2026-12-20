include $(TOPDIR)/rules.mk

PKG_NAME:=mediamtx
PKG_VERSION:=1.4.0
PKG_RELEASE:=10

PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/bluenviron/mediamtx/tar.gz/v$(PKG_VERSION)?
PKG_HASH:=8360d5e0337df599efb7a4200956caf59870965019140f976aba53673e81dc50

PKG_BUILD_DEPENDS:=golang/host
PKG_CONFIG_DEPENDS:=CONFIG_BUILD_PATENTED CONFIG_PACKAGE_libcamera
PKG_BUILD_PARALLEL:=1
PKG_BUILD_FLAGS:=no-mips16

GO_PKG:=github.com/bluenviron/mediamtx
GO_PKG_LDFLAGS_X:=github.com/bluenviron/mediamtx/internal/core.version=$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk
include ../../lang/golang/golang-package.mk
include $(INCLUDE_DIR)/nls.mk

# Original Makefile had this, but the Golang in our version doesn't seem to support it.
# GO_MOD_ARGS:=-buildvcs=false

define Package/mediamtx
  SECTION:=multimedia
  CATEGORY:=Multimedia
  TITLE:=MediaMTX
  URL:=https://github.com/bluenviron/mediamtx
  DEPENDS=$(GO_ARCH_DEPENDS) +videorate +PACKAGE_libcamera:libcamera +PACKAGE_libcamera:libfreetype +PACKAGE_libcamera&&BUILD_PATENTED:libx264 $(INTL_DEPENDS)
  MENU:=1
endef

# To support the rpicamera, there's a minimal binary that mediamtx spawns
# to read the stream. For now, we equate 'rpicamera' with 'libcamera'.
# Ideally, we'd have a separate config option, but if you define that option
# inside this package we seem to end up with some kind of recursive dependency
# issue as our dependencies are enabled by this as well.
ifneq ($(CONFIG_PACKAGE_libcamera),)
GO_PKG_TAGS:=rpicamera
MAKE_PATH=internal/protocols/rpicamera/exe
ifeq ($(CONFIG_BUILD_PATENTED),y)
MAKE_FLAGS += SOFTWARE_H264=1
endif

define Build/Compile
	$(call Build/Compile/Default)
	$(call GoPackage/Build/Compile)
endef

endif

define Build/Prepare
	$(call Build/Prepare/Default)
	$(CP) $(CURDIR)/files/srt_push.go $(PKG_BUILD_DIR)/
endef

define Package/mediamtx/conffiles
/etc/config/mediamtx
/etc/config/openmanet_video
endef

define Package/mediamtx/install
	$(call GoPackage/Package/Install/Bin,$(1))
	$(LN) videorate $(1)/usr/bin/openmanet-videorate
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) $(CURDIR)/files/mediamtx.init $(1)/etc/init.d/mediamtx

	$(INSTALL_BIN) $(CURDIR)/files/srt-push.init $(1)/etc/init.d/mediamtx-srt-push

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) $(CURDIR)/files/mediamtx.config $(1)/etc/config/mediamtx
	$(INSTALL_CONF) $(CURDIR)/files/openmanet_video.config $(1)/etc/config/openmanet_video
	$(if $(and $(CONFIG_PACKAGE_libcamera),$(CONFIG_BUILD_PATENTED)),$(INSTALL_DIR) $(1)/usr/share/mediamtx; $(INSTALL_DATA) $(CURDIR)/files/1440p.yaml $(1)/usr/share/mediamtx/1440p.yaml; touch $(1)/usr/share/mediamtx/software-h264)
endef

define Package/mediamtx/description
  Ready-to-use server and proxy that allows users to publish, read and proxy live video and audio streams through various protocols.

  If libcamera is enabled, it will try to build its rpicamera support.
endef

$(eval $(call GoBinPackage,mediamtx))
$(eval $(call BuildPackage,mediamtx))
