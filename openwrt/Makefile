# openwrt/Makefile
#
# OpenWRT Package Definition cho check_python.
# File này KHÔNG phải Makefile thông thường — nó dùng macro
# của OpenWRT Build System để cross-compile và đóng gói .ipk.
#
# Cách dùng: được gọi tự động bởi OpenWRT SDK, không gọi trực tiếp.

include $(TOPDIR)/rules.mk

PKG_NAME      := check_python
PKG_VERSION   := 1.0
PKG_RELEASE   := 1

PKG_BUILD_DIR := $(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

# --- Thông tin package (hiển thị trong opkg list) ---
define Package/check_python
  SECTION  := utils
  CATEGORY := Utilities
  TITLE    := Detect installed Python 3.9 version
  DEPENDS  := +libc
endef

define Package/check_python/description
  A small C utility that checks whether Python 3.9 is installed
  on the system, prints the version string, and writes a log to
  /tmp/python_ver.log. Built for OpenWRT on Raspberry Pi 4B.
endef

# --- Chuẩn bị source: copy vào thư mục build tạm của SDK ---
define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) $(CURDIR)/src/check_python.c $(PKG_BUILD_DIR)/
	$(CP) $(CURDIR)/src/Makefile $(PKG_BUILD_DIR)/
endef

# --- Cross-compile: SDK truyền CC/CFLAGS/LDFLAGS của target ARM ---
define Build/Compile
	$(MAKE) -C $(PKG_BUILD_DIR) \
		CC="$(TARGET_CC)" \
		CFLAGS="$(TARGET_CFLAGS)" \
		LDFLAGS="$(TARGET_LDFLAGS)"
endef

# --- Cài binary vào đúng vị trí trong rootfs ---
define Package/check_python/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/$(PKG_NAME) $(1)/usr/bin/
endef

# Dòng bắt buộc — đăng ký package với OpenWRT Build System
$(eval $(call BuildPackage,check_python))
