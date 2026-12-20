include $(TOPDIR)/rules.mk

PKG_NAME:=python-aiohttp
PKG_VERSION:=3.14.5
PKG_RELEASE:=1

PYPI_NAME:=aiohttp
PKG_HASH:=5558a7f5a05af9ecf744af91e5baefc436f93c9333e656c27ec253f9a6bbe178

PKG_LICENSE:=Apache-2.0 MIT
PKG_LICENSE_FILES:=LICENSE.txt vendor/llhttp/LICENSE
PKG_MAINTAINER:=info@openmanet.net
PKG_CPE_ID:=cpe:/a:aiohttp:aiohttp

PKG_BUILD_DEPENDS:=python-setuptools/host python-pkgconfig/host

include $(TOPDIR)/feeds/packages/lang/python/pypi.mk
include $(INCLUDE_DIR)/package.mk
include $(TOPDIR)/feeds/packages/lang/python/python3-package.mk

define Package/python3-aiohttp
  SECTION:=lang
  CATEGORY:=Languages
  SUBMENU:=Python
  TITLE:=Async http client/server framework (asyncio)
  URL:=https://github.com/aio-libs/aiohttp
  DEPENDS:= \
	+python3 \
	+python3-aiohappyeyeballs \
	+python3-aiosignal \
	+python3-attrs \
	+python3-frozenlist \
	+python3-multidict \
	+python3-propcache \
	+python3-yarl
endef

define Package/python3-aiohttp/description
  Asynchronous HTTP client/server framework for asyncio and Python3.
endef

$(eval $(call Py3Package,python3-aiohttp))
$(eval $(call BuildPackage,python3-aiohttp))
$(eval $(call BuildPackage,python3-aiohttp-src))
