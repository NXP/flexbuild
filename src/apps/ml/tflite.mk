# Copyright 2022-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# TensorFlow Lite C++ Library
# Version: 2.16.2

# DEPEND: protobuf-compiler + libprotobuf-dev + libprotoc-dev for protoc on host
# libpython3.13-dev python3-pybind11 on target

# run ./benchmark_model --external_delegate_path=<patch_to_libvx_delegate.so> --graph=<tflite_model.tflite>
#
# Yocto-like out-of-tree build. DEPENDS: flatbuffers. Builds against a PRIVATE
# recipe-sysroot = base sysroot + dependency pkgroots and installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

TFLITE_VERSION = tensorflow-lite-2.19.0

$(eval $(call pkg_dirs,tflite,apps/ml))
# out-of-tree build dir shared with the delegate recipes below
TFLITE_BUILD_DIR = $(tflite_B)

tflite: flatbuffers
	@$(call download_repo,tflite,apps/ml)
	 $(call patch_apply,tflite,apps/ml)
	 $(call pkg_make_sysroot,tflite,flatbuffers)
	 $(call pkg_prepare_build,tflite)
	 cd $(tflite_S)
	 if [ ! -f $(FBDIR)/dl/mobilenet.tgz ]; then
		$(call dl_by_wget,model_mobv1,mobilenet.tgz)
	 fi
	 if ! ls mobilenet_v1* >/dev/null 2>&1; then
		 tar xf $(FBDIR)/dl/mobilenet.tgz
	 fi
	 $(call fbprint_b,"tensorflow-lite")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(tflite_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(tflite_SYSROOT)"
	 export CMAKE_TLS_VERIFY=0
	 cmake  -S tensorflow/lite \
		-B $(tflite_B) \
		-DFETCHCONTENT_BASE_DIR="$(tflite_B)/_deps" \
		-DCMAKE_POLICY_DEFAULT_CMP0169=OLD \
		-DCMAKE_POLICY_DEFAULT_CMP0177=OLD \
		-DCMAKE_BUILD_TYPE=release \
		-DCMAKE_SYSTEM_NAME=Linux \
		-DCMAKE_SYSTEM_PROCESSOR=aarch64 \
		-DTFLITE_ENABLE_FLATBUFFERS=ON \
		-DTFLITE_HOST_TOOLS_DIR=/usr/bin \
		-DFETCHCONTENT_FULLY_DISCONNECTED=OFF \
		-DTFLITE_EVAL_TOOLS=on \
		-DTFLITE_ENABLE_OPENCL=ON \
		-DTFLITE_ENABLE_GPU=ON \
		-DTFLITE_BUILD_SHARED_LIB=on \
		-DTFLITE_ENABLE_NNAPI=off \
		-DTFLITE_ENABLE_NNAPI_VERBOSE_VALIDATION=on \
		-DTFLITE_ENABLE_RUY=on \
		-DTFLITE_ENABLE_XNNPACK=on \
		-DTFLITE_PYTHON_WRAPPER_BUILD_CMAKE2=on \
		-DTFLITE_ENABLE_EXTERNAL_DELEGATE=on $(LOG_MUTE)
	 VERBOSE=0 cmake --build $(tflite_B) --target all -- benchmark_model label_image $(LOG_MUTE)
	 cd $(tflite_B)
	 CI_BUILD_PYTHON=python3 BUILD_NUM_JOBS=$(JOBS) \
	   $(tflite_S)/tensorflow/lite/tools/pip_package/build_pip_package_with_cmake2.sh aarch64 $(LOG_MUTE)
	 $(CROSS_COMPILE)strip libtensorflow-lite.so*
	 mkdir -p $(tflite_PKGROOT)/usr/lib
	 cp -Pf libtensorflow-lite.so* $(tflite_PKGROOT)/usr/lib
	 install -d $(tflite_PKGROOT)/usr/include/tensorflow/lite
	 install -d $(tflite_PKGROOT)/usr/share/pkgconfig
	 install -d $(tflite_PKGROOT)/usr/include/tensorflow/core/public
	 install -d $(tflite_PKGROOT)/usr/include/tensorflow/core/platform
	 install -d $(tflite_PKGROOT)/usr/include/tsl/platform
	 install -d $(tflite_PKGROOT)/usr/lib/python3/dist-packages
	 install -d $(tflite_PKGROOT)/usr/lib/pkgconfig
	 cd $(tflite_S)/tensorflow/lite
	 find . -name "*.h" | xargs -I {} cp -af {} $(tflite_PKGROOT)/usr/include/tensorflow/lite
	 cp -af $(tflite_S)/tensorflow/core/public/version.h $(tflite_PKGROOT)/usr/include/tensorflow/core/public
	 rsync -avz $(tflite_S)/tensorflow/* $(tflite_PKGROOT)/usr/include/tensorflow/ $(LOG_MUTE)
	 cp -af $(FBDIR)/src/system/pkgconfig/tensorflow2-lite.pc $(tflite_PKGROOT)/usr/lib/pkgconfig
	 $(call fbprint_n,"install examples")
	 install -d $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 cd $(tflite_B)
	 $(CROSS_COMPILE)strip examples/label_image/label_image tools/benchmark/benchmark_model \
	     tools/evaluation/{coco_object_detection_run_eval,imagenet_image_classification_run_eval,inference_diff_run_eval}
	 install -m 0555 examples/label_image/label_image $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 install -m 0555 tools/benchmark/benchmark_model $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 install -m 0555 tools/evaluation/{coco_object_detection_run_eval,imagenet_image_classification_run_eval,inference_diff_run_eval} \
		 $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 $(call fbprint_n,"install label_image data")
	 cp -af $(tflite_S)/tensorflow/lite/examples/label_image/testdata/grace_hopper.bmp $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 cp -af $(tflite_S)/tensorflow/lite/java/ovic/src/testdata/labels.txt $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 $(call fbprint_n,"install mobilenet tflite file python example and pip package")
	 cp -af $(tflite_S)/mobilenet_*.tflite $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 cp -af $(tflite_S)/tensorflow/lite/examples/python/label_image.py $(tflite_PKGROOT)/usr/bin/$(TFLITE_VERSION)/examples
	 pip3 install --ignore-installed --disable-pip-version-check -vvv --platform linux_aarch64 -t $(tflite_PKGROOT)/usr/lib/python3/dist-packages \
		--no-cache-dir --upgrade --no-deps $(tflite_B)/tflite_pip/dist/tflite_runtime-*.whl $(LOG_MUTE)
	 find $(tflite_PKGROOT)/usr/lib/python3 -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
	 $(call fbprint_d,"tflite")



# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/tflite/debian. Requires 'make tflite' to have
# populated the recipe pkgroot first.
tflite_deb: tflite
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/tflite
