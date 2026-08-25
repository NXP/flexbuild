# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX Verisilicon Software ISP on imx8mp

# DEPENDS: libtinyxml2 systemd libdrm libg2d libjsoncpp-dev libboost-system1.74-dev libboost-thread1.74-dev

# disable the v4l_drm_test

# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_imx_isp_bin_url), so bumping the version only needs a
# single change in the YAML. Strip any double quotes that parse_yaml.py wraps
# around the URL before $(notdir), otherwise the trailing quote leaks into the
# installer name and the single-quoted flock string in dl_by_wget.
imx_isp_URL       := $(subst ",,$(repo_imx_isp_bin_url))
imx_isp_INSTALLER := $(notdir $(imx_isp_URL))

$(eval $(call pkg_dirs,imx_isp,apps/multimedia))
imx_isp_KUAPIINC := $(PKG_WORK_DIR)/imx_isp/include-kuapi

imx_isp: imx_gpu_g2d gpu_viv libdrm $(KHEADER_FILE)
	@$(call dl_by_wget,imx_isp_bin,$(imx_isp_INSTALLER))
	$(call pkg_make_sysroot,imx_isp,imx_gpu_g2d gpu_viv libdrm)
	$(call pkg_prepare_build,imx_isp)
	cd $(MMDIR)
	if [ ! -d "$(imx_isp_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_isp_INSTALLER)
		$(FBDIR)/dl/$(imx_isp_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_isp_INSTALLER)) imx_isp
	fi
	$(call fbprint_b,"imx_isp")
	cd $(imx_isp_S)/appshell
	sed -i '/v4l_drm_test/d' CMakeLists.txt
	sed -i 's/imx\///' display/DrmDisplay.cpp display/WlDisplay.cpp v4l_drm_test/video_test.cpp
	ln -sf ../../lib/aarch64-linux-gnu/libjsoncpp.so $(imx_isp_SYSROOT)/usr/local/lib/libjsoncpp.so
	mkdir -p $(imx_isp_SYSROOT)/usr/lib $(imx_isp_SYSROOT)/usr/include/
	cp -af $(PKG_PKGROOT_DIR)/kheader/usr/include/linux $(imx_isp_SYSROOT)/usr/include/ 2>/dev/null || true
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
	# Convenience variables for the install destinations to avoid repetition.
	isp_bindir=$(imx_isp_PKGROOT)/opt/imx8-isp/bin
	isp_libdir=$(imx_isp_PKGROOT)/usr/lib
	isp_incdir=$(imx_isp_PKGROOT)/usr/include
	install -d $$isp_bindir $$isp_libdir/systemd/system $$isp_incdir
	install -d $(imx_isp_PKGROOT)/etc/systemd/system/multi-user.target.wants
	# Binaries, XMLs and dewarp config go into the ISP bin dir.
	cp -af generated/release/bin/isp_media_server generated/release/bin/vvext \
		generated/release/bin/*.xml $$isp_bindir
	cp -af $(imx_isp_S)/dewarp/dewarp_config $$isp_bindir
	# Shared libraries and headers.
	cp -af generated/release/lib/*.so* $$isp_libdir
	cp -af generated/release/include/* $$isp_incdir
	# Startup scripts: install as executables, run.sh switches sh -> bash.
	install -m 0755 $(imx_isp_S)/imx/run.sh $(imx_isp_S)/imx/start_isp.sh $$isp_bindir
	sed -i 's/bin\/sh/bin\/bash/' $$isp_bindir/run.sh
	# Collect any sensor/driver blobs. These may be prebuilt in the source
	# tree ($(imx_isp_S)) or produced by the build under the release output
	# ($(imx_isp_B)/generated), e.g. os08a20.drv, so search both locations.
	find $(imx_isp_S) $(imx_isp_B)/generated -name "*.drv" -exec cp -f {} $$isp_bindir/ \;
	install -m 0644 $(imx_isp_S)/imx/imx8-isp.service $$isp_libdir/systemd/system/
	# On boards without a high-res camera dtb (e.g. default ov5640 dtb),
	# start_isp.sh exits 6 (NOTCONFIGURED). The upstream unit has
	# Restart=on-failure with a 5s delay, which storms the boot with up to
	# StartLimitBurst restarts and can race with / stall weston startup.
	# Prevent restart on exit code 6 so a missing camera dtb fails once and
	# stays quiet; a real camera dtb still starts the daemon normally.
	if ! grep -q '^RestartPreventExitStatus=6' $$isp_libdir/systemd/system/imx8-isp.service; then \
		sed -i '/^ExecStart=/i RestartPreventExitStatus=6' $$isp_libdir/systemd/system/imx8-isp.service; \
	fi

	ln -sf /lib/systemd/system/imx8-isp.service $(imx_isp_PKGROOT)/etc/systemd/system/multi-user.target.wants/imx8-isp.service

	$(call fbprint_d,"imx_isp")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_isp/debian. Requires 'make imx_isp' to have
# populated the recipe pkgroot first.
imx_isp_deb: imx_isp
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_isp
