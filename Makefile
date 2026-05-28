# Makefile (gốc)
#
# Host-level controller — điểm vào chính cho người dùng.
# Wrap toàn bộ lệnh docker run vào các target ngắn gọn.
#
# Yêu cầu trên máy host: chỉ cần Docker và Make.
#
# Targets:
#   make build-image  — build Docker image
#   make              — compile binary (x86, để test)
#   make run          — chạy app trong container
#   make package      — cross-compile + đóng gói .ipk cho aarch64
#   make clean        — dọn dẹp file build

# ---- Cấu hình ----
IMAGE     := hieunp5-openwrt:v1
WORKSPACE := /workspace/HieuNP5_Docker_Mock_Project
SDK       := /opt/openwrt-sdk
PKG       := check_python
ARCH      := aarch64_cortex-a72

.PHONY: all build-image run package clean

# all là target đầu tiên → là mặc định khi gõ 'make'
all:
	docker run --rm \
		-v $(PWD):$(WORKSPACE) \
		-w $(WORKSPACE)/src \
		$(IMAGE) \
		make

build-image:
	docker build -t $(IMAGE) .

run:
	docker run --rm \
		-v $(PWD):$(WORKSPACE) \
		-w $(WORKSPACE)/src \
		$(IMAGE) \
		./$(PKG)

package:
	docker run --rm \
		-v $(PWD):$(WORKSPACE) \
		$(IMAGE) /bin/bash -c "\
			mkdir -p $(SDK)/package/$(PKG)/src && \
			cp $(WORKSPACE)/src/check_python.c $(SDK)/package/$(PKG)/src/ && \
			cp $(WORKSPACE)/src/Makefile $(SDK)/package/$(PKG)/src/Makefile && \
			cp $(WORKSPACE)/openwrt/Makefile $(SDK)/package/$(PKG)/Makefile && \
			cd $(SDK) && \
			make defconfig && \
			make package/$(PKG)/compile V=s && \
			cp bin/packages/$(ARCH)/base/$(PKG)*.ipk $(WORKSPACE)/"

clean:
	docker run --rm \
		-v $(PWD):$(WORKSPACE) \
		-w $(WORKSPACE)/src \
		$(IMAGE) make clean
	rm -f *.ipk


