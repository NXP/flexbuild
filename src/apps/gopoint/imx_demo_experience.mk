# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# NXP Demo Experience Launcher
# GoPoint on i.MX Application Processors

# Depend:
# qt6-base-dev qt6-wayland qt6-declarative-dev
# qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-window qml6-module-qtquick-templates
# qml6-module-qtquick-layouts qml6-module-qtqml-workerscript qml6-module-qt5compat-graphicaleffects

$(eval $(call pkg_dirs,imx_demo_experience,apps/gopoint))

imx_demo_experience:
	@$(call download_repo,imx_demo_experience,apps/gopoint)
	 $(call patch_apply,imx_demo_experience,apps/gopoint)
	 $(call pkg_make_sysroot,imx_demo_experience)
	 $(call pkg_prepare_build,imx_demo_experience)
	 $(call fbprint_b,"imx_demo_experience")
	 export INSTALL_ROOT=$(imx_demo_experience_PKGROOT)
	 which qmake6 >/dev/null || { echo "Error: qmake6 not found"; exit 127; }
	 cd $(imx_demo_experience_S)
	 qmake6 -makefile -o Makefile demoexperience.pro -spec linux-aarch64-gnu-g++ $(LOG_MUTE)
	 sed -e "s|aarch64-linux-gnu-g++|aarch64-linux-gnu-g++ --sysroot=$(imx_demo_experience_SYSROOT)|g" \
	     -e "s|/usr/lib/x86_64-linux-gnu|$(imx_demo_experience_SYSROOT)/usr/lib/aarch64-linux-gnu|g" \
	     -e "s|/usr/include/x86_64-linux-gnu|$(imx_demo_experience_SYSROOT)/usr/include/aarch64-linux-gnu|g" \
	     -e '/-spec linux-aarch64-gnu-g++/d' -i Makefile
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install $(LOG_MUTE)
	 mkdir -p $(imx_demo_experience_PKGROOT)/usr/bin
	 mv $(imx_demo_experience_PKGROOT)/opt/demoexperience/bin/demoexperience $(imx_demo_experience_PKGROOT)/usr/bin/
	 rm -rf $(imx_demo_experience_PKGROOT)/opt
	 ln -sf demoexperience $(imx_demo_experience_PKGROOT)/usr/bin/gopoint
	 $(call fbprint_d,"imx_demo_experience")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_demo_experience/debian. Requires 'make imx_demo_experience' to have
# populated the recipe pkgroot first.
imx_demo_experience_deb: imx_demo_experience
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_demo_experience
