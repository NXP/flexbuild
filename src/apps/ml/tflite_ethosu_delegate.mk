# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# TensorFlow Lite Ethos-u Delegate on imx93

# DEPEND: tensorflow-lite ethosu-driver-stack libpython3.13-dev
#
# TFLITE_BUILD_DIR is defined in src/apps/ml/tflite.mk as the tflite
# out-of-tree build dir ($(tflite_B)).
#
# Yocto-like out-of-tree build. DEPENDS: tflite, ethosu_driver_stack. Builds
# against a PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and
# installs only into its own pkgroot (Yocto ${D}). The base sysroot is never
# modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,tflite_ethosu_delegate,apps/ml))

#tflite_ethosu_delegate:
tflite_ethosu_delegate: tflite ethosu_driver_stack ethosu_vela
	@$(call download_repo,tflite_ethosu_delegate,apps/ml)
	$(call patch_apply,tflite_ethosu_delegate,apps/ml)
	$(call fbprint_b,"tflite_ethosu_delegate")
	$(call pkg_make_sysroot,tflite_ethosu_delegate,tflite ethosu_driver_stack ethosu_vela)
	$(call pkg_prepare_build,tflite_ethosu_delegate)
	cd $(tflite_ethosu_delegate_S)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(tflite_ethosu_delegate_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(tflite_ethosu_delegate_SYSROOT)"
	export CXXFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -I$(tflite_ethosu_delegate_SYSROOT)/usr/include"
	export CMAKE_TLS_VERIFY=0
	# qemu-binfmt needs the aarch64 dynamic loader when cmake/make run target
	# binaries during configure/build (e.g. xnnpack microkernel generation).
	# Point QEMU_LD_PREFIX at this recipe-sysroot so the loader is found there
	# instead of requiring a host /lib/ld-linux-aarch64.so.1 symlink.
	export QEMU_LD_PREFIX=$(tflite_ethosu_delegate_SYSROOT)

	# The delegate ethosu_regor_converter.{h,cc} include regor.h and the
	# CMakeLists links the regor library (-lregor). regor is built by the
	# ethosu_vela recipe (where its sources live, ethosu/regor) which installs
	# regor.h + the SHARED libregor.so into its pkgroot. Adding ethosu_vela as a
	# build dependency overlays those files into this recipe-sysroot's
	# usr/{include,lib}, so the delegate cmake finds and links against them
	# without reaching into the vela source tree. libethosu_delegate.so keeps a
	# runtime dependency (DT_NEEDED) on libregor.so, which is shipped by the
	# ethosu_vela .deb into the runtime rootfs, so this package depends on
	# ethosu_vela at runtime.
	cmake  -S $(tflite_ethosu_delegate_S) \
		-B $(tflite_ethosu_delegate_B) -Wno-dev \
		-DPSIMD_SOURCE_DIR=$(TFLITE_BUILD_DIR)/psimd-source \
		-DFP16_SOURCE_DIR=$(TFLITE_BUILD_DIR)/FP16-source \
		-DFXDIV_SOURCE_DIR=$(TFLITE_BUILD_DIR)/FXdiv-source \
		-DPTHREADPOOL_SOURCE_DIR=$(TFLITE_BUILD_DIR)/pthreadpool-source \
		-DFARMHASH_SOURCE_DIR=$(TFLITE_BUILD_DIR)/farmhash \
		-DFETCHCONTENT_SOURCE_DIR_FLATBUFFERS=$(TFLITE_BUILD_DIR)/flatbuffers \
		-DFETCHCONTENT_SOURCE_DIR_RUY=$(TFLITE_BUILD_DIR)/ruy \
		-DFETCHCONTENT_SOURCE_DIR_XNNPACK=$(TFLITE_BUILD_DIR)/xnnpack \
		-DFETCHCONTENT_SOURCE_DIR_GEMMLOWP=$(TFLITE_BUILD_DIR)/gemmlowp \
		-DFETCHCONTENT_SOURCE_DIR_ABSEIL-CPP=$(TFLITE_BUILD_DIR)/abseil-cpp \
		-DFETCHCONTENT_SOURCE_DIR_CPUINFO=$(TFLITE_BUILD_DIR)/cpuinfo \
		-DFETCHCONTENT_SOURCE_DIR_EIGEN=$(TFLITE_BUILD_DIR)/eigen \
		-DFETCHCONTENT_FULLY_DISCONNECTED=OFF \
		-DFETCHCONTENT_SOURCE_DIR_TENSORFLOW=$(tflite_S) \
		-DTFLITE_LIB_LOC=$(tflite_ethosu_delegate_SYSROOT)/usr/lib/libtensorflow-lite.so \
		-DPython_INCLUDE_DIRS=$(tflite_ethosu_delegate_SYSROOT)/usr/include/python3.13 \
		-DPython_EXECUTABLE=$(tflite_ethosu_delegate_SYSROOT)/usr/bin/python3.13 \
		-DPython_LIBRARY=$(tflite_ethosu_delegate_SYSROOT)/usr/lib/aarch64-linux-gnu/libpython3.13.so $(LOG_MUTE)
	$(MAKE) -C $(tflite_ethosu_delegate_B) ethosu_delegate $(LOG_MUTE)
	$(CROSS_COMPILE)strip $(tflite_ethosu_delegate_B)/libethosu_delegate.so
	mkdir -p $(tflite_ethosu_delegate_PKGROOT)/usr/lib
	install -m 0644 $(tflite_ethosu_delegate_B)/libethosu_delegate.so $(tflite_ethosu_delegate_PKGROOT)/usr/lib
	$(call fbprint_d,"tflite_ethosu_delegate")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/tflite_ethosu_delegate/debian. Requires 'make tflite_ethosu_delegate' to have
# populated the recipe pkgroot first.
tflite_ethosu_delegate_deb: tflite_ethosu_delegate
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/tflite_ethosu_delegate
