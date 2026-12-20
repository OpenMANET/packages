include $(TOPDIR)/rules.mk

PKG_NAME:=python-propcache
PKG_VERSION:=0.5.4
PKG_RELEASE:=1

PYPI_NAME:=propcache
PKG_HASH:=ff6b113f50bc066a698db5d944d2c6dc7507168dd3341e255a8892fd0715a558

PKG_LICENSE:=Apache-2.0
PKG_LICENSE_FILES:=LICENSE
PKG_MAINTAINER:=info@openmanet.net

PKG_BUILD_DEPENDS:=python-setuptools/host python-expandvars/host

# The C extension needs Cython >= 3.2.0, but OpenWrt 25.12's packages feed
# has Cython 3.1.5. Build the pure-Python implementation, which propcache
# also uses whenever its C module is missing.
PYTHON3_PKG_BUILD_CONFIG_SETTINGS:=pure-python=true

include $(TOPDIR)/feeds/packages/lang/python/pypi.mk
include $(INCLUDE_DIR)/package.mk
include $(TOPDIR)/feeds/packages/lang/python/python3-package.mk

define Package/python3-propcache
  SECTION:=lang
  CATEGORY:=Languages
  SUBMENU:=Python
  TITLE:=Fast property caching
  URL:=https://github.com/aio-libs/propcache
  DEPENDS:=+python3-light
endef

define Package/python3-propcache/description
propcache provides cached_property and under_cached_property, the
property caching that yarl and aiohttp use.
endef

$(eval $(call Py3Package,python3-propcache))
$(eval $(call BuildPackage,python3-propcache))
$(eval $(call BuildPackage,python3-propcache-src))
