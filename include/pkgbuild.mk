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
#   RECIPE_SYSROOT : sysroot used for cross compilation. A recipe with NO
#                    package dependencies uses BASE_SYSROOT directly. A recipe
#                    WITH dependencies gets a PRIVATE per-recipe sysroot
#                    assembled from BASE_SYSROOT + the dependency pkgroot(s).
#   D (pkgroot)    : per-recipe install dir (Yocto ${D}). "install" lands here
#                    (DESTDIR=D). There is NO shared apps staging dir; every
#                    package installs only into its own pkgroot, and a
#                    downstream package composes its recipe-sysroot from
#                    base sysroot + the dependency pkgroots.
#
# Usage in a component .mk (example, no dependencies):
#
#   $(eval $(call pkg_dirs,libdrm))
#   libdrm:
#       @$(call download_repo,libdrm,apps/graphics)
#       $(call patch_apply,libdrm,apps/graphics)
#       $(call pkg_check_sysroot,libdrm)
#       ... configure with S=$(libdrm_S) B=$(libdrm_B) sysroot=$(libdrm_SYSROOT)
#       ... install with DESTDIR=$(libdrm_PKGROOT)
#
# Usage with dependencies (recipe-private sysroot = base + dep pkgroots):
#
#   $(eval $(call pkg_dirs,weston))
#   weston: libdrm wayland_protocols
#       ...
#       $(call pkg_make_sysroot,weston,libdrm wayland_protocols)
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
# Produces:
#   $(1)_S       - source dir (read-only, out-of-tree build)
#   $(1)_B       - out-of-tree build dir
#   $(1)_PKGROOT - per-recipe install dir (Yocto ${D})
#   $(1)_SYSROOT - sysroot for cross compile (defaults to BASE_SYSROOT; a
#                  dependent recipe overrides this via pkg_make_sysroot)
define pkg_dirs
$(1)_SRCSUB  := $(if $(2),$(2),apps/graphics/$(1))
$(1)_S       := $(PKGDIR)/$$($(1)_SRCSUB)
$(1)_B       := $(PKG_WORK_DIR)/$(1)/build_$(DISTROTYPE)_$(ARCH)
$(1)_PKGROOT := $(PKG_PKGROOT_DIR)/$(1)
$(1)_SYSROOT := $(BASE_SYSROOT)
endef


# pkg_check_sysroot: verify the read-only base sysroot exists and keep it
# read-only. Use in recipes that build directly against the base sysroot.
#   $(1) = recipe name
define pkg_check_sysroot
	test -d $(BASE_SYSROOT) || { echo "ERROR: base sysroot $(BASE_SYSROOT) not found"; exit 1; }
endef


# pkg_make_sysroot: build a PRIVATE per-recipe sysroot for a recipe that has
# package dependencies. It is assembled as base sysroot + the pkgroot(s) of the
# listed dependency packages. The base sysroot itself is never modified.
#
# To avoid duplicating the (large) base sysroot for every recipe, the base is
# populated as a HARDLINK FARM (cp -al): every file in the recipe-sysroot is a
# hardlink to the single physical copy under BASE_SYSROOT, so no file data is
# duplicated on disk. Only ONE physical BASE_SYSROOT ever exists.
#
# Dependency pkgroots are then overlaid with "cp --remove-destination": when a
# dependency provides a file that already exists (as a hardlink to the base),
# the existing link is removed first and a fresh copy is written. This breaks
# the hardlink instead of writing THROUGH it, so the read-only BASE_SYSROOT
# file is never modified.
#   $(1) = recipe name
#   $(2) = space separated list of dependency recipe names
# NOTE: the caller must have set $(1)_SYSROOT to the private path, e.g.
#   $(1)_SYSROOT := $(PKG_WORK_DIR)/$(1)/recipe-sysroot
define pkg_make_sysroot
	test -d $(BASE_SYSROOT) || { echo "ERROR: base sysroot $(BASE_SYSROOT) not found"; exit 1; }
	rm -rf $($(1)_SYSROOT)
	mkdir -p $($(1)_SYSROOT)
	cp -al $(BASE_SYSROOT)/. $($(1)_SYSROOT)/
	for dep in $(2); do \
	    if [ -d $(PKG_PKGROOT_DIR)/$$dep ]; then \
	        cp -af --remove-destination $(PKG_PKGROOT_DIR)/$$dep/. $($(1)_SYSROOT)/ ; \
	    fi ; \
	done
endef


# pkg_prepare_build: clean+create the out-of-tree build dir and pkgroot.
#   $(1) = recipe name
define pkg_prepare_build
	rm -rf $($(1)_B) $($(1)_PKGROOT)
	mkdir -p $($(1)_B) $($(1)_PKGROOT)
endef
