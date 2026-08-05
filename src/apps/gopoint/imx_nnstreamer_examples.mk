# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# NNStreamer Examples on i.MX platforms

# NNStreamer Examples LICENSE: BSD-3-Clause

# DEPENDS:  glib-2.0 gstreamer1.0 nnstreamer

$(eval $(call pkg_dirs,imx_nnstreamer_examples,apps/gopoint))

IMX_NNSTREANER_DIR = $(GPNT_APPS_FOLDER)/scripts/machine_learning/nnstreamer

imx_nnstreamer_examples: gstreamer gst_plugins_base libdrm tflite flatbuffers gst_plugins_good
	@$(call download_repo,imx_nnstreamer_examples,apps/gopoint)
	 $(call patch_apply,imx_nnstreamer_examples,apps/gopoint)
	 $(call pkg_make_sysroot,imx_nnstreamer_examples,gstreamer gst_plugins_base libdrm tflite flatbuffers gst_plugins_good)
	 $(call pkg_prepare_build,imx_nnstreamer_examples)
	 $(call fbprint_b,"imx_nnstreamer_examples")
	 cd $(imx_nnstreamer_examples_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_nnstreamer_examples_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_nnstreamer_examples_SYSROOT)"
	 export CXXFLAGS="-I$(imx_nnstreamer_examples_SYSROOT)/usr/include/ -I$(imx_nnstreamer_examples_SYSROOT)/usr/include/gstreamer-1.0 \
		-L$(imx_nnstreamer_examples_SYSROOT)/usr/lib -lgstreamer-1.0"
	 export CFLAGS="-I$(imx_nnstreamer_examples_SYSROOT)/usr/include/ -L$(imx_nnstreamer_examples_SYSROOT)/usr/lib -lgstreamer-1.0"
	 export PKG_CONFIG_LIBDIR=$(imx_nnstreamer_examples_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(imx_nnstreamer_examples_SYSROOT)/usr/lib/pkgconfig
	 export PKG_CONFIG_PATH=$(imx_nnstreamer_examples_SYSROOT)/usr/share/pkgconfig:$(imx_nnstreamer_examples_SYSROOT)/usr/lib/pkgconfig
	 export PKG_CONFIG_SYSROOT_DIR=$(imx_nnstreamer_examples_SYSROOT)
	 cmake  -S $(imx_nnstreamer_examples_S) -B $(imx_nnstreamer_examples_B) -DCMAKE_BUILD_TYPE=release -DCMAKE_EXE_LINKER_FLAGS="-L$(imx_nnstreamer_examples_SYSROOT)/usr/lib -Wl,-rpath-link,$(imx_nnstreamer_examples_SYSROOT)/usr/lib -lgstallocators-1.0" $(LOG_MUTE)
	 cmake --build $(imx_nnstreamer_examples_B) --target all $(LOG_MUTE)
	 DESTDIR=$(imx_nnstreamer_examples_PKGROOT) cmake --install $(imx_nnstreamer_examples_B) --prefix /usr $(LOG_MUTE)
	 mkdir -p $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)
	 cp -rf LICENSE $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)
	 cp -rf SCR-* $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR) 2>/dev/null || true
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/classification
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/classification_detection
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/detection
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/dual_classification
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/emotion_detection
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/face_detection
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/object_detection
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/pose
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/pose_estimation
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/pose_face
	 install -d 0755 $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/semantic_segmentation
	 cp -af $(imx_nnstreamer_examples_B)/object-detection/* $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/object_detection/
	 cp -af $(imx_nnstreamer_examples_B)/pose-estimation/* $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/pose_estimation/
	 cp -af $(imx_nnstreamer_examples_B)/classification/* $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/classification/
	 cp -af $(imx_nnstreamer_examples_B)/mixed-demos/example_classification_and_detection_tflite $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/classification_detection/
	 cp -af $(imx_nnstreamer_examples_B)/mixed-demos/example_double_classification_tflite $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/dual_classification/
	 cp -af $(imx_nnstreamer_examples_B)/face-processing/example_face_detection_tflite $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/face_detection/
	 cp -af $(imx_nnstreamer_examples_B)/face-processing/example_emotion_classification_tflite $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/emotion_detection/
	 cp -af $(imx_nnstreamer_examples_B)/mixed-demos/example_face_and_pose_detection_tflite $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/pose_face/
	 cp -af $(imx_nnstreamer_examples_B)/semantic-segmentation/example_segmentation_deeplab_v3_tflite $(imx_nnstreamer_examples_PKGROOT)/$(IMX_NNSTREANER_DIR)/semantic_segmentation/
	 $(call fbprint_d,"imx_nnstreamer_examples")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_nnstreamer_examples/debian. Requires 'make imx_nnstreamer_examples' to have
# populated the recipe pkgroot first.
imx_nnstreamer_examples_deb: imx_nnstreamer_examples
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_nnstreamer_examples
