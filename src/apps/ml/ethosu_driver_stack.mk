# Copyright 2023-2024,2026, NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# The Linux driver stack for Arm(R) Ethos(TM)-U provides an example of how a rich operating system like Linux can
# dispatch inferences to an Arm Cortex(R)-M subsystem, consisting of an Arm Cortex-M of choice and an Arm Ethos-U NPU.

# depend: libflatbuffers-dev on target

# COMPATIBLE_MACHINE: imx93
#
# Yocto-like out-of-tree build. DEPENDS: flatbuffers. Builds against a PRIVATE
# recipe-sysroot = base sysroot + dependency pkgroots and installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

PYTHON_SITEPACKAGES_DIR = "/usr/lib/python3/dist-packages"

$(eval $(call pkg_dirs,ethosu_driver_stack,apps/ml))

ethosu_driver_stack: flatbuffers
	@$(call download_repo,ethosu_driver_stack,apps/ml)
	 $(call patch_apply,ethosu_driver_stack,apps/ml)
	 $(call fbprint_b,"ethosu_driver_stack")
	 $(call pkg_make_sysroot,ethosu_driver_stack,flatbuffers)
	 $(call pkg_prepare_build,ethosu_driver_stack)
	 cd $(ethosu_driver_stack_S)
	 export CC="$(CROSS_COMPILE)gcc"
	 export CXX="$(CROSS_COMPILE)g++"
	 export LDFLAGS="--sysroot=$(ethosu_driver_stack_SYSROOT) -L$(ethosu_driver_stack_SYSROOT)/usr/lib"
	 export CPPFLAGS="--sysroot=$(ethosu_driver_stack_SYSROOT) -I$(ethosu_driver_stack_SYSROOT)/usr/include"
	 mkdir -p $(ethosu_driver_stack_B)/dist
	 cmake  -S $(ethosu_driver_stack_S) \
		-B $(ethosu_driver_stack_B) $(LOG_MUTE)
	 $(MAKE) -C $(ethosu_driver_stack_B) $(LOG_MUTE)
	 DESTDIR=$(ethosu_driver_stack_PKGROOT) cmake --install $(ethosu_driver_stack_B) --prefix /usr --strip $(LOG_MUTE)
	 NO_FETCH_BUILD=1 \
	 STAGING_INCDIR=$(ethosu_driver_stack_SYSROOT)/usr/include \
	 STAGING_LIBDIR=$(ethosu_driver_stack_SYSROOT)/usr/lib \
	 python3 setup.py bdist_wheel --verbose --dist-dir $(ethosu_driver_stack_B)/dist build_ext \
		 --library-dirs $(ethosu_driver_stack_B)/driver_library $(LOG_MUTE)
	 mkdir -p $(ethosu_driver_stack_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/ethosu
	 cp -f build/lib.linux-*-cpython*/ethosu/interpreter.cpython-*-linux-gnu.so $(ethosu_driver_stack_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/ethosu
	 rename -f "s/x86_64/aarch64/" $(ethosu_driver_stack_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/ethosu/*.so
	 $(call fbprint_d,"ethosu_driver_stack")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/ethosu_driver_stack/debian. Requires 'make ethosu_driver_stack' to have
# populated the recipe pkgroot first.
ethosu_driver_stack_deb: ethosu_driver_stack
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/ethosu_driver_stack
