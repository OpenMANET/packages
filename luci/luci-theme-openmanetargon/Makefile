include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI OpenMANET Argon Theme
# +rpcd breaks a Kconfig loop; see morse-micro/openmanet-morse-stack.
LUCI_DEPENDS:=+morse-mode +rpcd

PKG_LICENSE:=Apache-2.0

CONFIG_LUCI_CSSTIDY:=

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
