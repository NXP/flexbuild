# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# DEPEND: tensorflow-lite neutron
#
# Yocto-like out-of-tree build. DEPENDS: tflite, neutron. Builds against a
# PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and installs only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# TFLITE_BUILD_DIR is defined in src/apps/ml/tflite.mk. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,tflite_neutron_delegate,apps/ml))

tflite_neutron_delegate: tflite neutron
	@$(call download_repo,tflite_neutron_delegate,apps/ml)
	$(call patch_apply,tflite_neutron_delegate,apps/ml)
	$(call fbprint_b,"tflite_neutron_delegate")
	$(call pkg_make_sysroot,tflite_neutron_delegate,tflite neutron)
	$(call pkg_prepare_build,tflite_neutron_delegate)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(tflite_neutron_delegate_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(tflite_neutron_delegate_SYSROOT)"
	export CXXFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -I$(tflite_neutron_delegate_SYSROOT)/usr/include"
	export CFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -I$(tflite_neutron_delegate_SYSROOT)/usr/include"
	export CMAKE_TLS_VERIFY=0
	# qemu-binfmt needs the aarch64 dynamic loader when cmake/make run target
	# binaries during configure/build (e.g. xnnpack microkernel generation).
	# Point QEMU_LD_PREFIX at this recipe-sysroot so the loader is found there
	# instead of requiring a host /lib/ld-linux-aarch64.so.1 symlink.
	export QEMU_LD_PREFIX=$(tflite_neutron_delegate_SYSROOT)
	cd $(tflite_neutron_delegate_S)
	cmake  -S $(tflite_neutron_delegate_S) \
		-B $(tflite_neutron_delegate_B) \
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
		-Wno-dev -DCMAKE_POLICY_DEFAULT_CMP0169=OLD \
		-DCMAKE_SYSTEM_NAME=Linux \
		-DTFLITE_HOST_TOOLS_DIR="/usr" \
		-DCMAKE_SYSTEM_PROCESSOR=aarch64 \
		-DXNNPACK_TARGET_PROCESSOR=arm64 \
		-DCMAKE_C_FLAGS="-DCPUINFO_ARCH_ARM64=1 -DCPUINFO_ARCH_X86=0 -I$(tflite_neutron_delegate_SYSROOT)/usr/include -L$(tflite_neutron_delegate_SYSROOT)/usr/lib -lNeutronDriver" \
		-DCMAKE_CXX_FLAGS="-DCPUINFO_ARCH_ARM64=1 -DCPUINFO_ARCH_X86=0 -I$(tflite_neutron_delegate_SYSROOT)/usr/include -L$(tflite_neutron_delegate_SYSROOT)/usr/lib -lNeutronDriver" \
		-DCMAKE_BUILD_TYPE=Release \
		-DFETCHCONTENT_FULLY_DISCONNECTED=OFF \
		-DFETCHCONTENT_SOURCE_DIR_TENSORFLOW=$(tflite_S) \
		-DTENSORFLOW_SOURCE_DIR=$(tflite_S) \
		-DTFLITE_LIB_LOC=$(tflite_neutron_delegate_SYSROOT)/usr/lib/libtensorflow-lite.so \
		-DPython_EXECUTABLE=$(tflite_neutron_delegate_SYSROOT)/usr/bin/python3.13 \
		-DCMAKE_EXE_LINKER_FLAGS="-L$(tflite_neutron_delegate_SYSROOT)/usr/lib" $(LOG_MUTE)
	 $(MAKE) -C $(tflite_neutron_delegate_B) $(LOG_MUTE)
	 $(CROSS_COMPILE)strip $(tflite_neutron_delegate_B)/libneutron_delegate.so
	 mkdir -p $(tflite_neutron_delegate_PKGROOT)/usr/lib
	 install -m 0644 $(tflite_neutron_delegate_B)/libneutron_delegate.so $(tflite_neutron_delegate_PKGROOT)/usr/lib
	 $(call fbprint_d,"tflite_neutron_delegate")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/tflite_neutron_delegate/debian. Requires 'make tflite_neutron_delegate' to have
# populated the recipe pkgroot first.
tflite_neutron_delegate_deb: tflite_neutron_delegate
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/tflite_neutron_delegate
