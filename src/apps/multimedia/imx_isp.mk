# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX Verisilicon Software ISP on imx8mp

# DEPENDS: libtinyxml2 systemd libdrm libg2d libjsoncpp-dev libboost-system1.74-dev libboost-thread1.74-dev

# disable the v4l_drm_test

$(eval $(call pkg_dirs,imx_isp,apps/multimedia))
imx_isp_SYSROOT := $(PKG_WORK_DIR)/imx_isp/recipe-sysroot
imx_isp_KUAPIINC := $(PKG_WORK_DIR)/imx_isp/include-kuapi

imx_isp: imx_gpu_g2d gpu_viv libdrm $(KHEADER_FILE)
	@$(call dl_by_wget,imx_isp_bin,imxisp.bin)
	$(call pkg_make_sysroot,imx_isp,imx_gpu_g2d gpu_viv libdrm)
	$(call pkg_prepare_build,imx_isp)
	cd $(MMDIR)
	if [ ! -d "$(imx_isp_S)" ]; then
		chmod +x $(FBDIR)/dl/imxisp.bin
		$(FBDIR)/dl/imxisp.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_imx_isp_bin_url))) imx_isp
	fi
	$(call fbprint_b,"imx_isp")
	cd $(imx_isp_S)/appshell
	sed -i '/v4l_drm_test/d' CMakeLists.txt
	sed -i 's/imx\///' display/DrmDisplay.cpp display/WlDisplay.cpp v4l_drm_test/video_test.cpp
	ln -sf ../../lib/aarch64-linux-gnu/libjsoncpp.so $(imx_isp_SYSROOT)/usr/local/lib/libjsoncpp.so
	mkdir -p $(imx_isp_SYSROOT)/usr/lib $(imx_isp_SYSROOT)/usr/include/
	# libg2d is provided by the imx_gpu_g2d dependency (already merged into the
	# recipe-sysroot by pkg_make_sysroot). Source it from that dependency's
	# pkgroot rather than this recipe's own pkgroot, which pkg_prepare_build
	# empties.
	cp -af $(imx_gpu_g2d_PKGROOT)/usr/lib/libg2d*.so* $(imx_isp_SYSROOT)/usr/lib 2>/dev/null || true
	# The NXP kernel uapi linux headers come from the kheader install dir.
	cp -af $(PKG_PKGROOT_DIR)/kheader/usr/include/linux $(imx_isp_SYSROOT)/usr/include/ 2>/dev/null || true
	# DrmDisplay.cpp uses NXP dma-buf extensions (DMA_BUF_IOCTL_PHYS, struct
	# dma_buf_phys) that exist only in the NXP kernel uapi linux/dma-buf.h.
	# Because CC/CXX use --sysroot, usr/include is a system dir and its
	# linux/dma-buf.h is shadowed by the toolchain built-in linux headers.
	# Stage the NXP kernel headers into a non-standard include dir and add a
	# plain -I (searched before the toolchain built-in dirs).
	rm -rf $(imx_isp_KUAPIINC)
	mkdir -p $(imx_isp_KUAPIINC)/linux
	cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux/. \
	    $(imx_isp_KUAPIINC)/linux/ 2>/dev/null || true
	mkdir -p $(imx_isp_B) && cd $(imx_isp_B)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_isp_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_isp_SYSROOT)"
	cmake $(imx_isp_S)/appshell -G "Unix Makefiles" \
		-DBOOST_LIBRARYDIR=$(imx_isp_SYSROOT)/usr/lib/aarch64-linux-gnu \
		-DBoost_INCLUDE_DIR=$(imx_isp_SYSROOT)/usr/include \
		-DSDKTARGETSYSROOT=$(imx_isp_SYSROOT) \
		-DCMAKE_BUILD_TYPE=release \
		-DISP_VERSION=ISP8000NANO_V1802 \
		-DPLATFORM=ARM64 \
		-DQTLESS=1 \
		-DFULL_SRC_COMPILE=1 \
		-DWITH_DRM=1 \
		-DWITH_DWE=1 \
		-DTUNINGEXT=1 \
		-DSUBDEV_V4L2=1 \
		-DPARTITION_BUILD=0 \
		-D3A_SRC_BUILD=0 \
		-DIMX_G2D=ON \
		-Wno-dev \
		-DCMAKE_C_FLAGS="-I$(imx_isp_KUAPIINC) -I$(imx_isp_SYSROOT)/usr/include -I$(imx_isp_SYSROOT)/usr/include/libdrm \
			-I$(imx_isp_S)/utils3rd/3rd/jsoncpp/include -Wno-error=variadic-macros -Wno-error=pedantic" \
		-DCMAKE_CXX_FLAGS="-I$(imx_isp_KUAPIINC) -I$(imx_isp_SYSROOT)/usr/include -I$(imx_isp_SYSROOT)/usr/include/libdrm \
			-I$(imx_isp_S)/utils3rd/3rd/jsoncpp/include -Wno-error=variadic-macros -Wno-error=pedantic" $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	install -d $(imx_isp_PKGROOT)/opt/imx8-isp/bin
	install -d $(imx_isp_PKGROOT)/usr/lib/systemd/system $(imx_isp_PKGROOT)/usr/include
	install -d $(imx_isp_PKGROOT)/etc/systemd/system/multi-user.target.wants
	cp -af generated/release/bin/isp_media_server $(imx_isp_PKGROOT)/opt/imx8-isp/bin
	cp -af generated/release/bin/vvext $(imx_isp_PKGROOT)/opt/imx8-isp/bin
	cp -af generated/release/lib/*.so* $(imx_isp_PKGROOT)/usr/lib
	cp -af generated/release/include/* $(imx_isp_PKGROOT)/usr/include
	cp -af generated/release/bin/*.xml $(imx_isp_PKGROOT)/opt/imx8-isp/bin
	cp -af $(imx_isp_S)/dewarp/dewarp_config $(imx_isp_PKGROOT)/opt/imx8-isp/bin
	cp -f $(imx_isp_S)/imx/run.sh $(imx_isp_PKGROOT)/opt/imx8-isp/bin
	cp -af $(imx_isp_S)/imx/start_isp.sh $(imx_isp_PKGROOT)/opt/imx8-isp/bin
	chmod +x $(imx_isp_PKGROOT)/opt/imx8-isp/bin/run.sh
	chmod +x $(imx_isp_PKGROOT)/opt/imx8-isp/bin/start_isp.sh
	sed -i 's/bin\/sh/bin\/bash/' $(imx_isp_PKGROOT)/opt/imx8-isp/bin/run.sh
	find $(imx_isp_S) -name "*.drv" | xargs -I {} cp -f {} $(imx_isp_PKGROOT)/opt/imx8-isp/bin/
	if ! grep -q After= $(imx_isp_S)/imx/imx8-isp.service; then
		 sed -i "5 a\After=gdm3.service" $(imx_isp_S)/imx/imx8-isp.service
	fi
	install -m 0644 $(imx_isp_S)/imx/imx8-isp.service $(imx_isp_PKGROOT)/usr/lib/systemd/system/
	$(call fbprint_d,"imx_isp")
