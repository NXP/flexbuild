#
# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# Author: Andy Tang <andy.tang@nxp.com>
#
# ----------------------------------------------------------------------------
# pkgbuild.mk - Yocto-like per-recipe build helper for src/apps components.
#
# This provides a single, reusable definition of the Yocto/OpenEmbedded style
# directory layout used to build every app component as an isolated package
# (so each can later be turned into a Debian .deb):
#
#   S (source)     : read-only upstream source tree, built OUT-OF-TREE only.
#   B (build)      : dedicated out-of-tree build directory.
#   BASE_SYSROOT   : shared, read-only base sysroot. Constructed before any
#                    recipe runs and must ALWAYS remain unchanged.
#   RECIPE_SYSROOT : PRIVATE per-recipe sysroot used for cross compilation.
#                    Every recipe (with or without dependencies) gets its own
#                    recipe-sysroot assembled from BASE_SYSROOT + the dependency
#                    pkgroot(s). BASE_SYSROOT itself is never used as a build
#                    sysroot directly, so it can never be modified or deleted.

#   D (pkgroot)    : per-recipe install dir (Yocto ${D}). "install" lands here
#                    (DESTDIR=D). There is NO shared apps staging dir; every
#                    package installs only into its own pkgroot, and a
#                    downstream package composes its recipe-sysroot from
#                    base sysroot + the dependency pkgroots.
#
# The interface is UNIFORM for every recipe: declare the recipe (and its
# dependency list, if any) with pkg_dirs, then always call pkg_make_sysroot.
# pkg_make_sysroot always builds the same thing - a private per-recipe
# recipe-sysroot = base sysroot (hardlink farm) + the dependency pkgroots. When
# a recipe has no dependencies the overlay step is simply a no-op, so there is
# no special case: every recipe is handled identically.

#
# Usage in a component .mk (example, no dependencies):
#
#   $(eval $(call pkg_dirs,libdrm))
#   libdrm:
#       @$(call download_repo,libdrm,apps/graphics)
#       $(call patch_apply,libdrm,apps/graphics)
#       $(call pkg_make_sysroot,libdrm)
#       ... configure with S=$(libdrm_S) B=$(libdrm_B) sysroot=$(libdrm_SYSROOT)
#       ... install with DESTDIR=$(libdrm_PKGROOT)
#
# Usage with dependencies (recipe-private sysroot = base + dep pkgroots):
#
#   $(eval $(call pkg_dirs,weston,apps/graphics,libdrm wayland_protocols))
#   weston: libdrm wayland_protocols
#       ...
#       $(call pkg_make_sysroot,weston)
#       ... use $(weston_SYSROOT) as --sysroot / STAGING_DIR
# ----------------------------------------------------------------------------



# Shared base sysroot. Constructed before any recipe runs; must stay unchanged.
BASE_SYSROOT := $(FBOUTDIR)/rfs/rootfs_$(DISTRIB_VERSION)_debian_$(SOCFAMILY)_sysroot

# Root of all per-recipe work (build) and install (pkgroot) directories.
PKG_WORK_DIR    := $(FBOUTDIR)/work
PKG_PKGROOT_DIR := $(FBOUTDIR)/pkgroot


# pkg_dirs: define the standard S/B/PKGROOT/SYSROOT variables for a recipe.
#   $(1) = recipe name (e.g. libdrm)
#   $(2) = component source subdir under $(PKGDIR) (default: apps/graphics/$(1))
#   $(3) = space separated list of dependency recipe names (empty for none)
# Produces:
#   $(1)_S       - source dir (read-only, out-of-tree build)
#   $(1)_B       - out-of-tree build dir
#   $(1)_PKGROOT - per-recipe install dir (Yocto ${D})
#   $(1)_DEPS    - the dependency list (remembered for pkg_make_sysroot)
#   $(1)_SYSROOT - PRIVATE per-recipe sysroot path
#                  ($(PKG_WORK_DIR)/$(1)/recipe-sysroot). This is ALWAYS a
#                  per-recipe path, whether or not the recipe has dependencies,
#                  so the shared BASE_SYSROOT is never used directly as a build
#                  sysroot and can never be modified or deleted by a recipe.
define pkg_dirs
$(1)_SRCSUB  := $(if $(2),$(2),apps/graphics)/$(1)
$(1)_S       := $(PKGDIR)/$$($(1)_SRCSUB)
$(1)_B       := $(PKG_WORK_DIR)/$(1)/build_$(DISTROTYPE)_$(ARCH)
$(1)_PKGROOT := $(PKG_PKGROOT_DIR)/$(1)
$(1)_DEPS    := $(strip $(3))
$(1)_SYSROOT := $(PKG_WORK_DIR)/$(1)/recipe-sysroot
endef


# pkg_make_sysroot: build the PRIVATE per-recipe sysroot the recipe cross
# compiles against. This is the SINGLE, unified entry point for every recipe,
# and behaves identically whether or not the recipe has dependencies:
#
#   $(1)_SYSROOT is always a per-recipe path ($(PKG_WORK_DIR)/$(1)/recipe-sysroot,
#   set by pkg_dirs). It is assembled as base sysroot + the pkgroot(s) of the
#   dependency packages (the dependency step is simply a no-op when there are no
#   dependencies). The shared BASE_SYSROOT itself is never modified or deleted.
#
#   To avoid duplicating the (large) base sysroot for every recipe, the base is
#   populated as a HARDLINK FARM (cp -al): every file in the recipe-sysroot is a
#   hardlink to the single physical copy under BASE_SYSROOT, so no file data is
#   duplicated on disk. Only ONE physical BASE_SYSROOT ever exists.
#
#   Dependency pkgroots are then overlaid with "cp -al --remove-destination":
#   each dependency file is HARDLINKED into the recipe-sysroot too (no file data
#   is duplicated). --remove-destination first removes the existing entry
#   (which, for a file also present in the base, is a hardlink to the base copy)
#   and then creates a fresh hardlink to the dependency pkgroot file. Because the
#   old link is removed instead of written THROUGH, neither the read-only
#   BASE_SYSROOT nor the dependency pkgroot is ever modified.
#
#   $(1) = recipe name
#   $(2) = space separated list of dependency recipe names (optional; defaults
#          to the $(1)_DEPS list captured by pkg_dirs)
define pkg_make_sysroot
	test -d $(BASE_SYSROOT) || { echo "ERROR: base sysroot $(BASE_SYSROOT) not found"; exit 1; }
	rm -rf $($(1)_SYSROOT)
	mkdir -p $($(1)_SYSROOT)
	cp -al $(BASE_SYSROOT)/. $($(1)_SYSROOT)/
	for dep in $(if $(2),$(2),$($(1)_DEPS)); do \
	    if [ -d $(PKG_PKGROOT_DIR)/$$dep ]; then \
	        cp -al --remove-destination $(PKG_PKGROOT_DIR)/$$dep/. $($(1)_SYSROOT)/ ; \
	    fi ; \
	done
endef



# pkg_prepare_build: clean+create the out-of-tree build dir and pkgroot.
#   $(1) = recipe name
define pkg_prepare_build
	rm -rf $($(1)_B) $($(1)_PKGROOT)
	mkdir -p $($(1)_B) $($(1)_PKGROOT)
endef
