# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# NXP PDM to PCM Software Decimation SIMD Library
#
# Built from source (git) instead of the prebuilt .bin release, following the
# meta-imx recipe imx-sw-pdm_git.bb. The upstream build uses clang to cross
# compile for aarch64; CLANGCC/CLANGCXX carry the compiler/flags while the
# top Makefile also relies on CC/CXX/STRIP for the final link and strip steps.


$(eval $(call pkg_dirs,imx_sw_pdm,apps/multimedia))

# clang cross compilation settings (mirrors Yocto TOOLCHAIN = "clang")
#
# The Debian target sysroot only ships the shared runtime (libstdc++.so.6),
# not the gcc runtime start files (crtbeginS.o ...) or the linker-time dev
# symlink libstdc++.so. Those live in the host gcc-cross toolchain. Point
# clang at that toolchain with --gcc-install-dir so it can find crt objects
# and -lstdc++ at link time, while still using the target sysroot for headers
# and shared libraries. The install dir is discovered at build time so we do
# not hardcode the gcc major version.
imx_sw_pdm_TARGET  := aarch64-linux-gnu
imx_sw_pdm_GCCDIR  := $(shell ls -d /usr/lib/gcc-cross/$(imx_sw_pdm_TARGET)/* 2>/dev/null | sort -V | tail -1)
imx_sw_pdm_CLANGCC  := clang --target=$(imx_sw_pdm_TARGET) --sysroot=$(imx_sw_pdm_SYSROOT) --gcc-install-dir=$(imx_sw_pdm_GCCDIR)
imx_sw_pdm_CLANGCXX := clang++ --target=$(imx_sw_pdm_TARGET) --sysroot=$(imx_sw_pdm_SYSROOT) --gcc-install-dir=$(imx_sw_pdm_GCCDIR)

imx_sw_pdm:
	@$(call download_repo,imx_sw_pdm,apps/multimedia,submod)
	$(call patch_apply,imx_sw_pdm,apps/multimedia)
	$(call pkg_make_sysroot,imx_sw_pdm)
	$(call pkg_prepare_build,imx_sw_pdm)
	$(call fbprint_b,"imx_sw_pdm")
	cd $(imx_sw_pdm_S)
	export CC="$(imx_sw_pdm_CLANGCC)"
	export CXX="$(imx_sw_pdm_CLANGCXX)"
	# pick whichever llvm-strip name is on PATH (plain, then versioned)
	export STRIP="$$(command -v llvm-strip || command -v llvm-strip-18 || echo llvm-strip)"
	$(MAKE) \
	   CLANGCC="$(imx_sw_pdm_CLANGCC)" \
	   CLANGCXX="$(imx_sw_pdm_CLANGCXX)" \
	   SDKTARGETSYSROOT="$(imx_sw_pdm_SYSROOT)" $(LOG_MUTE)
	# install (mirrors do_install in imx-sw-pdm_git.bb)
	install -d $(imx_sw_pdm_PKGROOT)/usr/bin/imx-mm
	install -m 0755 $(imx_sw_pdm_S)/release/imx-sw-pdm $(imx_sw_pdm_PKGROOT)/usr/bin/imx-mm
	install -d $(imx_sw_pdm_PKGROOT)/usr/lib
	install -m 0644 $(imx_sw_pdm_S)/release/libimxswpdm.so* $(imx_sw_pdm_PKGROOT)/usr/lib
	ln -sf -r $(imx_sw_pdm_PKGROOT)/usr/lib/libimxswpdm.so.* $(imx_sw_pdm_PKGROOT)/usr/lib/libimxswpdm.so
	install -d $(imx_sw_pdm_PKGROOT)/usr/lib/pkgconfig
	install -m 0644 $(imx_sw_pdm_S)/libimxswpdm.pc $(imx_sw_pdm_PKGROOT)/usr/lib/pkgconfig
	install -d $(imx_sw_pdm_PKGROOT)/usr/include/imx-mm/audio-codec/swpdm
	install -m 0644 $(imx_sw_pdm_S)/include/imx-swpdm.h $(imx_sw_pdm_PKGROOT)/usr/include/imx-mm/audio-codec/swpdm
	$(call fbprint_d,"imx_sw_pdm")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_sw_pdm/debian. Requires 'make imx_sw_pdm' to have
# populated the recipe pkgroot first.
imx_sw_pdm_deb: imx_sw_pdm
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_sw_pdm
