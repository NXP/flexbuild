# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,qbman_userspace,apps/networking))

qbman_userspace:
	@$(call fbprint_b,"qbman_userspace")
	 $(call download_repo,qbman_userspace,apps/networking)
	 $(call patch_apply,qbman_userspace,apps/networking)
	 $(call pkg_check_sysroot,qbman_userspace)
	 $(call pkg_prepare_build,qbman_userspace)
	 cd $(qbman_userspace_S)
	 export PREFIX=/usr
	 export ARCH=aarch64
	 $(MAKE) $(LOG_MUTE)
	 mkdir -p $(qbman_userspace_PKGROOT)/usr/lib $(qbman_userspace_PKGROOT)/usr/include
	 cp -f lib_aarch64_static/libqbman.a $(qbman_userspace_PKGROOT)/usr/lib
	 cp -f include/*.h $(qbman_userspace_PKGROOT)/usr/include
	 $(call fbprint_d,"qbman_userspace")
