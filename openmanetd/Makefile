include $(TOPDIR)/rules.mk

PKG_NAME:=openmanetd

PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/OpenMANET/openmanetd.git

# Firmware setup resolves main once so every make invocation uses the same
# commit and OpenWrt names the APK and source archive after that snapshot.
-include $(TOPDIR)/.openmanetd-source.mk
ifneq ($(OPENMANETD_BUILD_COMMIT),)
  PKG_SOURCE_DATE:=$(OPENMANETD_BUILD_DATE)
  PKG_SOURCE_VERSION:=$(OPENMANETD_BUILD_COMMIT)
  # Fetch the resolved Git commit directly without using a source mirror.
  PKG_MIRROR_HASH:=x
else
  # Standalone feed and SDK builds use a pinned source by default.
  PKG_SOURCE_DATE:=2026-12-20
  PKG_SOURCE_VERSION:=0ef9c17ae5fc2ba3c54844423c79aa43052e7abc
  PKG_MIRROR_HASH:=652518247986db32067bce390bbdf36232b2b48ff0ff64d47d5f75a74450323f
endif

PKG_LICENSE:=MIT
PKG_MAINTAINER:=Corey Wagehoft

PKG_BUILD_DEPENDS:=golang/host
PKG_BUILD_PARALLEL:=1
PKG_BUILD_FLAGS:=no-mips16 gc-sections lto

GO_PKG:=github.com/openmanet/openmanetd
# Ship only the daemon, not developer tools under scripts/.
GO_PKG_BUILD_PKG:=$(GO_PKG)
GO_PKG_LDFLAGS:=-s -w
# Deferred: include/download.mk sets PKG_VERSION inside package.mk.
GO_PKG_LDFLAGS_X=github.com/openmanet/openmanetd/cmd.version=$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk
include ../lang/golang/golang-package.mk

# miniaudio (via gen2brain/malgo) hardcodes -msse2 in its CGO flags for any
# GOARCH that isn't arm/arm64, breaking the mipsle cross-compile used by
# halowlink2 (ramips/mt7621) and ht-hd01-v2 (ramips/mt76x8). The noasm build
# tag falls back to scalar C. Documented in openmanetd's own CLAUDE.md.
ifeq ($(GO_ARCH),mipsle)
  GO_PKG_TAGS:=noasm
endif

# Explicit runtime deps (correct OpenWrt syntax)
RDEPENDS:$(PKG_NAME) += libopusfile

define Package/openmanetd
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=OpenMANET Manager
  DEPENDS:=$(GO_ARCH_DEPENDS) +kmod-batman-adv +alfred +libc @IPV6 +libnl-tiny +librt \
		+libopus +libevdev +alsa-lib +kmod-usb-core +kmod-usb-audio \
		+kmod-sound-core +libopusfile +hidapi +libpam
endef

define Package/openmanetd/description
A management application for openmanetd written in Go.
Includes:
- comms: A multicast push-to-talk voice application written in Go using PortAudio, Opus, and evdev.
endef

define Build/Configure
	# Compile Alfred Bindings
	$(MAKE) -C $(PKG_BUILD_DIR)/internal/alfred/alfred CC="$(TARGET_CC)"

	$(call GoPackage/Build/Configure,$(1))
	$(call Build/Configure/Default,$(1))
endef

MAKE_FLAGS += \
	LIBNL_NAME="libnl-tiny" \
	LIBNL_GENL_NAME="libnl-tiny" \

# config.yml is listed by name as well: 25.12 only records the sha256 of
# files (lib/apk/packages/*.conffiles_static), not of files in a listed
# directory, and board packages check that sum before putting their own
# default in place (bsp-common openmanet-board-defaults).
define Package/openmanetd/conffiles
/etc/openmanetd/
/etc/openmanetd/config.yml
/etc/config/openmanetd
endef

define Package/openmanetd/install
	# Strip and upx the binary if we're building for mipsel
	# This will compress the binary on mipsel hardware
	if [ "$(GOARCH)" = "mipsle" ]; then \
		upx --lzma --best $(GO_PKG_BUILD_BIN_DIR)/$(PKG_NAME) || true; \
	fi

	$(call GoPackage/Package/Install/Bin,$(1))

	$(INSTALL_DIR) $(1)/etc/openmanetd/
	$(INSTALL_CONF) $(CURDIR)/files/sample_config.yml $(1)/etc/openmanetd/config.yml
	$(INSTALL_DIR) $(1)/etc/config/
	$(INSTALL_CONF) $(CURDIR)/files/openmanetd.config $(1)/etc/config/openmanetd
	$(INSTALL_DIR) $(1)/etc/init.d/
	$(INSTALL_BIN) $(CURDIR)/files/openmanetd.init $(1)/etc/init.d/openmanetd
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) $(CURDIR)/files/95-openmanet-video-options $(1)/etc/uci-defaults/95-openmanet-video-options
	$(INSTALL_DIR) $(1)/etc/sysctl.d/
	$(INSTALL_DATA) $(CURDIR)/files/20-openmanetd-net.conf $(1)/etc/sysctl.d/20-openmanetd-net.conf
endef

$(eval $(call GoBinPackage,openmanetd))
$(eval $(call BuildPackage,openmanetd))
