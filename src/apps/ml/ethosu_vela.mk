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
	 $(call pkg_check_sysroot,ethosu_vela)
	 $(call pkg_prepare_build,ethosu_vela)
	 cd $(ethosu_vela_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(ethosu_vela_SYSROOT) -I$(ethosu_vela_SYSROOT)/usr/include/python3.13"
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
	 if [ -f $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin/vela ]; then
	     mv $(ethosu_vela_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin/vela $(ethosu_vela_PKGROOT)/usr/bin/
	 fi
	 $(call fbprint_d,"ethosu_vela")
