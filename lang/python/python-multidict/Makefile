include $(TOPDIR)/rules.mk

PKG_NAME:=python-multidict
PKG_VERSION:=7.3.0
PKG_RELEASE:=1

PYPI_NAME:=multidict
PKG_HASH:=585b872616cf8b13fb406ade703174f8adc7787e947e2819ce7558cb6e56ae1c

PKG_LICENSE:=Apache-2.0
PKG_LICENSE_FILES:=LICENSE
PKG_MAINTAINER:=info@openmanet.net

# setup.py also builds the _testcyapi test module whenever Cython can be
# imported, so whether the package had it depended on what was built
# before. Always have Cython, and leave the module out below: upstream's
# release wheels don't contain it.
PKG_BUILD_DEPENDS:=python-setuptools/host python-cython/host

include $(TOPDIR)/feeds/packages/lang/python/pypi.mk
include $(INCLUDE_DIR)/package.mk
include $(TOPDIR)/feeds/packages/lang/python/python3-package.mk

define Package/python3-multidict
  SECTION:=lang
  CATEGORY:=Languages
  SUBMENU:=Python
  TITLE:=multidict implementation
  URL:=https://github.com/aio-libs/multidict
  DEPENDS:=+python3-light
endef

define Package/python3-multidict/description
Multidict is dict-like collection of key-value pairs where key might be
occurred more than once in the container.
endef

define Py3Package/python3-multidict/filespec
+|$(PYTHON3_PKG_DIR)
-|$(PYTHON3_PKG_DIR)/multidict/_testcyapi.*
endef

$(eval $(call Py3Package,python3-multidict))
$(eval $(call BuildPackage,python3-multidict))
$(eval $(call BuildPackage,python3-multidict-src))
