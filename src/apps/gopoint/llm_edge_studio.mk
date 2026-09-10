# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# llm_edge_studio - NXP launcher (Qt/QML) for Large Language Models (LLMs)
# accelerated by the Ara240 DNPU at the edge.
#
# Mirrors the Yocto recipe (meta-nxp-demo-experience:
# recipes-examples/imx-llm-edge-studio/imx-llm-edge-studio_2.0.1.bb), which
# inherits qt6-cmake and builds the llm_edge_studio binary, then installs the
# prebuilt share/doc trees and launcher scripts shipped in the source.
#
# Depends on the Qt6 host tools (native /usr) and cross Qt libraries in the base
# sysroot. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,llm_edge_studio,apps/gopoint))

llm_edge_studio:
	@$(call download_repo,llm_edge_studio,apps/gopoint)
	 $(call patch_apply,llm_edge_studio,apps/gopoint)
	 $(call pkg_make_sysroot,llm_edge_studio)
	 $(call pkg_prepare_build,llm_edge_studio)
	 $(call fbprint_b,"llm_edge_studio")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(llm_edge_studio_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(llm_edge_studio_SYSROOT)"
	 QEMU_LD_PREFIX=$(llm_edge_studio_SYSROOT) \
		cmake \
		-S $(llm_edge_studio_S) \
		-B $(llm_edge_studio_B) \
		-D CMAKE_BUILD_TYPE=Release \
		-D QT_HOST_PATH=/usr \
		-D Qt6Core_Config_EXECUTABLE_MOC=/usr/lib/qt6/libexec/moc \
		-D Qt6Core_Config_EXECUTABLE_RCC=/usr/lib/qt6/libexec/rcc \
		-D CMAKE_SYSROOT="$(llm_edge_studio_SYSROOT)" $(LOG_MUTE)
	 QEMU_LD_PREFIX=$(llm_edge_studio_SYSROOT) \
		cmake --build $(llm_edge_studio_B) $(LOG_MUTE)
	 # Install the built binary and the prebuilt share/doc trees + scripts,
	 # matching the Yocto do_install.
	 install -d $(llm_edge_studio_PKGROOT)/usr/share/llm-edge-studio
	 install -m 0755 $(llm_edge_studio_B)/llm_edge_studio $(llm_edge_studio_PKGROOT)/usr/share/llm-edge-studio
	 install -d $(llm_edge_studio_PKGROOT)/usr/bin
	 cp -rf $(llm_edge_studio_S)/llm-edge-studio/usr/share/llm-edge-studio $(llm_edge_studio_PKGROOT)/usr/share
	 install -m 0755 $(llm_edge_studio_S)/llm-edge-studio/usr/bin/run_llm_edge_studio $(llm_edge_studio_PKGROOT)/usr/bin/run_llm_edge_studio
	 install -d $(llm_edge_studio_PKGROOT)/usr/share/doc/llm-edge-studio
	 cp -rf $(llm_edge_studio_S)/llm-edge-studio/usr/share/doc/llm-edge-studio $(llm_edge_studio_PKGROOT)/usr/share/doc
	 install -m 0755 $(llm_edge_studio_S)/scripts/launch_llm_edge_studio.sh $(llm_edge_studio_PKGROOT)/usr/share/llm-edge-studio/
	 $(call fbprint_d,"llm_edge_studio")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/llm_edge_studio/debian. Requires 'make llm_edge_studio' to
# have populated the recipe pkgroot first.
llm_edge_studio_deb: llm_edge_studio
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/llm_edge_studio
