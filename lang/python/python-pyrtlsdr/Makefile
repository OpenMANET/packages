include $(TOPDIR)/rules.mk

PKG_NAME:=python-pyrtlsdr
PKG_VERSION:=0.5.2
PKG_RELEASE:=1
PYPI_NAME:=pyrtlsdr
PKG_HASH:=3d48621e3d17548ab8de344bfe405560bd76277f134755e8a88cef8ea39e2bc4
PKG_LICENSE:=GPL-3.0-or-later
PKG_MAINTAINER:=info@openmanet.net

include $(TOPDIR)/feeds/packages/lang/python/pypi.mk
include $(INCLUDE_DIR)/package.mk
include $(TOPDIR)/feeds/packages/lang/python/python3-package.mk

define Package/python3-pyrtlsdr
  SECTION:=lang
  CATEGORY:=Languages
  SUBMENU:=Python
  TITLE:=Python bindings for RTL-SDR
  URL:=https://pypi.org/project/pyrtlsdr/
  DEPENDS:=+python3 +python3-numpy +librtlsdr
endef

$(eval $(call Py3Package,python3-pyrtlsdr))
$(eval $(call BuildPackage,python3-pyrtlsdr))
