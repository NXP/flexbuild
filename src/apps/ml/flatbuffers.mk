# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# https://github.com/google/flatbuffers
# Memory Efficient Serialization Library

# The native version 2.0.8 of Debian 12 libflatbuffers-dev doesn't match the required version 23.5.26 used for NNStreamer build.
#
# Need to build twice, ons is for arm64, one is for x86_64
#
# Yocto-like out-of-tree build. No package dependencies; the cross build
# reads from the read-only base sysroot and installs only into its own
# pkgroot (Yocto ${D}). The native flatc is a build-host tool. Downstream
# recipes (ethosu_driver_stack, ...) consume this pkgroot via their
# recipe-sysroot. The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,flatbuffers,apps/ml))

flatbuffers:
	@$(call download_repo,flatbuffers,apps/ml)
	 $(call patch_apply,flatbuffers,apps/ml)
	 $(call fbprint_b,"flatbuffers")
	 $(call pkg_make_sysroot,flatbuffers)
	 $(call pkg_prepare_build,flatbuffers)
	 cd $(flatbuffers_S)
	 mkdir -p $(flatbuffers_B)/build_native
	 cmake -S $(flatbuffers_S) \
		   -B $(flatbuffers_B)/build_native \
		   -DFLATBUFFERS_BUILD_TESTS=OFF \
		   -DFLATBUFFERS_BUILD_SHAREDLIB=OFF \
		   -DFLATBUFFERS_BUILD_FLATC=ON $(LOG_MUTE)
	 cmake --build $(flatbuffers_B)/build_native --target flatc $(LOG_MUTE)
	 install -Dm755 $(flatbuffers_B)/build_native/flatc /usr/local/bin/flatc; \
	 \
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(flatbuffers_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(flatbuffers_SYSROOT)"
	 cmake  -S $(flatbuffers_S) \
		-B $(flatbuffers_B) \
		-DCMAKE_CXX_FLAGS="-I$(flatbuffers_SYSROOT)/usr/include" \
		-DFLATBUFFERS_BUILD_TESTS=OFF \
		-DFLATBUFFERS_BUILD_SHAREDLIB=ON $(LOG_MUTE)
	 cmake --build $(flatbuffers_B) --target all $(LOG_MUTE)
	 DESTDIR=$(flatbuffers_PKGROOT) cmake --install $(flatbuffers_B) --prefix /usr $(LOG_MUTE)
	 $(call fbprint_d,"flatbuffers")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/flatbuffers/debian. Requires 'make flatbuffers' to have
# populated the recipe pkgroot first.
flatbuffers_deb: flatbuffers
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/flatbuffers
