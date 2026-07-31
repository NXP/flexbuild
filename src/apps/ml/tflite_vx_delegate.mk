# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# TensorFlow Lite VX Delegate used on imx8*

# DEPEND: tensorflow-lite tim-vx

# ./benchmark_model --external_delegate_path=<patch_to_libvx_delegate.so> --graph=<tflite_model.tflite>
#
# Yocto-like out-of-tree build. DEPENDS: tflite, tim_vx. Builds against a
# PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and installs only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# TFLITE_BUILD_DIR is defined in src/apps/ml/tflite.mk. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,tflite_vx_delegate,apps/ml))

tflite_vx_delegate: tflite tim_vx
	@$(call download_repo,tflite_vx_delegate,apps/ml)
	$(call patch_apply,tflite_vx_delegate,apps/ml)
	$(call fbprint_b,"tflite_vx_delegate")
	$(call pkg_make_sysroot,tflite_vx_delegate,tflite tim_vx)
	$(call pkg_prepare_build,tflite_vx_delegate)
	cd $(tflite_vx_delegate_S)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(tflite_vx_delegate_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(tflite_vx_delegate_SYSROOT)"
	export CXXFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -I$(tflite_vx_delegate_SYSROOT)/usr/include/python3.13"
	cmake  -S $(tflite_vx_delegate_S) \
		-B $(tflite_vx_delegate_B) -Wno-dev \
		-DPSIMD_SOURCE_DIR=$(TFLITE_BUILD_DIR)/psimd-source \
		-DKLEIDIAI_SOURCE_DIR=$(TFLITE_BUILD_DIR)/kleidiai-source \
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
		-DCMAKE_SYSTEM_NAME=Linux \
		-DTFLITE_HOST_TOOLS_DIR="/usr" \
		-DCMAKE_SYSTEM_PROCESSOR=aarch64 \
		-DXNNPACK_TARGET_PROCESSOR=arm64 \
		-DTIM_VX_INSTALL=$(tflite_vx_delegate_SYSROOT)/usr \
		-DFETCHCONTENT_SOURCE_DIR_TENSORFLOW=$(tflite_S) \
		-DTFLITE_LIB_LOC=$(tflite_vx_delegate_SYSROOT)/usr/lib/libtensorflow-lite.so $(LOG_MUTE)
	$(MAKE) -C $(tflite_vx_delegate_B) vx_delegate $(LOG_MUTE)
	$(CROSS_COMPILE)strip $(tflite_vx_delegate_B)/libvx_delegate.so
	mkdir -p $(tflite_vx_delegate_PKGROOT)/usr/lib
	cp -f $(tflite_vx_delegate_B)/libvx_delegate.so $(tflite_vx_delegate_PKGROOT)/usr/lib
	install -d $(tflite_vx_delegate_PKGROOT)/usr/include/tensorflow-lite-vx-delegate
	cp --parents -f vsi_npu_custom_op.h op_map.h utils.h delegate_main.h examples/util.h \
	   $(tflite_vx_delegate_PKGROOT)/usr/include/tensorflow-lite-vx-delegate
	$(call fbprint_d,"tflite_vx_delegate")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/tflite_vx_delegate/debian. Requires 'make tflite_vx_delegate' to have
# populated the recipe pkgroot first.
tflite_vx_delegate_deb: tflite_vx_delegate
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/tflite_vx_delegate
