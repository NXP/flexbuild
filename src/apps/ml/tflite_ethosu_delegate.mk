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
tflite_ethosu_delegate_SYSROOT := $(PKG_WORK_DIR)/tflite_ethosu_delegate/recipe-sysroot

tflite_ethosu_delegate: tflite ethosu_driver_stack
	@$(call download_repo,tflite_ethosu_delegate,apps/ml)
	$(call patch_apply,tflite_ethosu_delegate,apps/ml)
	$(call fbprint_b,"tflite_ethosu_delegate")
	$(call pkg_make_sysroot,tflite_ethosu_delegate,tflite ethosu_driver_stack)
	$(call pkg_prepare_build,tflite_ethosu_delegate)
	cd $(tflite_ethosu_delegate_S)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(tflite_ethosu_delegate_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(tflite_ethosu_delegate_SYSROOT)"
	export CXXFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -I$(tflite_ethosu_delegate_SYSROOT)/usr/include"
	export CMAKE_TLS_VERIFY=0
	ln -sf /usr/aarch64-linux-gnu/lib/ld-linux-aarch64.so.1 /lib/ld-linux-aarch64.so.1
	# The delegate ethosu_regor_converter.{h,cc} include regor.h and the
	# CMakeLists links the regor library (-lregor). The regor sources live in
	# the ethosu_vela source tree (ethosu/regor) and are NOT staged by any other
	# recipe, so build the regor shared library here (cross compiled against the
	# same recipe-sysroot), then stage regor.h + libregor.so into the sysroot so
	# the delegate cmake can find and link against them.
	rm -rf $(tflite_ethosu_delegate_B)-regor
	cmake -S $(ethosu_vela_S)/ethosu/regor -B $(tflite_ethosu_delegate_B)-regor -Wno-dev \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_MAKE_PROGRAM=/usr/bin/make \
		-DREGOR_ENABLE_TESTING=OFF -DREGOR_ENABLE_WERROR=OFF -DREGOR_ENABLE_LTO=OFF $(LOG_MUTE)
	$(MAKE) -C $(tflite_ethosu_delegate_B)-regor regor-shared $(LOG_MUTE)
	install -m 0644 $(ethosu_vela_S)/ethosu/regor/include/regor.h $(tflite_ethosu_delegate_SYSROOT)/usr/include/
	install -m 0755 $(tflite_ethosu_delegate_B)-regor/libregor.so $(tflite_ethosu_delegate_SYSROOT)/usr/lib/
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
	rm -f /lib/ld-linux-aarch64.so.1
	$(call fbprint_d,"tflite_ethosu_delegate")
