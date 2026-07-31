# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# The firmware of Cortex-M33 for Arm Ethos-U NPU on imx93

# COMPATIBLE_MACHINE: imx93

# RDEPEND: python3-flatbuffers python3-numpy python3-lxml
#
# Yocto-like build. No package dependencies; the cross build reads from the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

PYTHON_SITEPACKAGES_DIR = "/usr/lib/python3/dist-packages"

$(eval $(call pkg_dirs,ethosu_vela,apps/ml))

ethosu_vela:
	@$(call download_repo,ethosu_vela,apps/ml)
	 $(call patch_apply,ethosu_vela,apps/ml)
	 $(call fbprint_b,"ethosu_vela")
	 $(call pkg_make_sysroot,ethosu_vela)
	 $(call pkg_prepare_build,ethosu_vela)
	 cd $(ethosu_vela_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(ethosu_vela_SYSROOT) -I$(ethosu_vela_SYSROOT)/usr/include/python3.13"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(ethosu_vela_SYSROOT)"
	 export LDFLAGS="-L$(ethosu_vela_PKGROOT)/usr/lib -L$(ethosu_vela_SYSROOT)/usr/lib/aarch64-linux-gnu"
	 mkdir -p $(ethosu_vela_B)/dist $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR) $(ethosu_vela_PKGROOT)/usr/bin/
	 NO_FETCH_BUILD=1 ARCH=arm64 \
	 STAGING_INCDIR=$(ethosu_vela_SYSROOT)/usr/include \
	 STAGING_LIBDIR=$(ethosu_vela_SYSROOT)/usr/lib/aarch64-linux-gnu \
	 python3 setup.py bdist_wheel --verbose --dist-dir $(ethosu_vela_B)/dist $(LOG_MUTE)
	 pip3 install --ignore-installed --disable-pip-version-check -t $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR) \
	      --no-cache-dir --no-deps $(ethosu_vela_B)/dist/ethos_u_vela*.whl $(LOG_MUTE)
	 cp -rfa build/lib.linux-*cpython*/ethosu $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)
	 rename -f "s/x86_64/aarch64/" $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/ethosu/*.so
	 rm -rf $(ethosu_vela_PKGROOT)/data
	 find $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR) -type d -name __pycache__ -prune -exec rm -rf {} +
	 # Build the regor SHARED library from the in-tree ethosu/regor sources and
	 # install regor.h + libregor.so into this recipe pkgroot. In upstream Yocto
	 # regor is built as part of the vela recipe (setup.py ext_modules), so it
	 # belongs here next to its sources.
	 #
	 # libregor.so is a real runtime shared object: it is listed in the vela
	 # debian/install (usr/lib/libregor.so*) so it is packaged into the vela
	 # .deb and shipped into the runtime rootfs, following normal Linux shared
	 # library conventions. Downstream recipes (e.g. the tflite ethosu delegate,
	 # whose CMakeLists links a bare "regor"/-lregor) pick up regor.h and
	 # libregor.so through their recipe-sysroot overlay when they add ethosu_vela
	 # as a build dependency, so they link against the shared library and depend
	 # on it at runtime. regor.h is a build-time-only header and is not packaged.
	 rm -rf $(ethosu_vela_B)/regor
	 cmake -S $(ethosu_vela_S)/ethosu/regor -B $(ethosu_vela_B)/regor -Wno-dev \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_MAKE_PROGRAM=/usr/bin/make \
		-DREGOR_ENABLE_TESTING=OFF -DREGOR_ENABLE_WERROR=OFF -DREGOR_ENABLE_LTO=OFF $(LOG_MUTE)
	 $(MAKE) -C $(ethosu_vela_B)/regor regor-shared $(LOG_MUTE)
	 install -d $(ethosu_vela_PKGROOT)/usr/include $(ethosu_vela_PKGROOT)/usr/lib
	 install -m 0644 $(ethosu_vela_S)/ethosu/regor/include/regor.h $(ethosu_vela_PKGROOT)/usr/include/
	 install -m 0755 $(ethosu_vela_B)/regor/libregor.so $(ethosu_vela_PKGROOT)/usr/lib/
	 if [ -f $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin/vela ]; then
	     mv $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin/vela $(ethosu_vela_PKGROOT)/usr/bin/
	 fi
	 $(call fbprint_d,"ethosu_vela")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/ethosu_vela/debian. Requires 'make ethosu_vela' to have
# populated the recipe pkgroot first.
ethosu_vela_deb: ethosu_vela
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/ethosu_vela
