# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
# 
# The System Manager (SM) is an application that runs on a Cortex-M processor on many NXP i.MX processors.
# The Cortex-M is the boot core, runs the boot ROM which loads the SM (and other boot code),
# and then branches to the SM. The SM then configures some aspects of the hardware such as isolation
# mechanisms and then starts other cores in the system. After starting these cores, it enters a service
# mode where it provides access to clocking, power, sensor, and pin control via a client RPC API based
# on ARM's System Control and Management Interface (SCMI). To facilitate isolation between cores,
# the SM partitions the SoC into logical machines (LM) which have statically configurable access rights
# to both hardware and RPC API calls.


# The M core (Cortex-M) cross toolchain used to build the SM.
# The download URL is defined by 'mcore_toolchain' in configs/sdk.yml,
# which is parsed into the make variable repo_mcore_toolchain_url (.sdk.cfg).
# The archive file name and the top level directory it extracts to are both
# derived from the URL, so bumping the version in sdk.yml is the only change needed.
MCORE_TOOLCHAIN_URL     := $(subst ",,$(repo_mcore_toolchain_url))
MCORE_TOOLCHAIN_TARBALL := $(notdir $(MCORE_TOOLCHAIN_URL))
MCORE_TOOLCHAIN_NAME    := $(basename $(basename $(MCORE_TOOLCHAIN_TARBALL)))
MCORE_TOOLCHAIN_DIR     := /usr/$(MCORE_TOOLCHAIN_NAME)


# Download (via the configs/sdk.yml url) and install the M core toolchain into /usr.
# dl_by_wget is idempotent (skips the download if the tarball already exists) and
# the extraction is skipped when the toolchain is already installed.
imx_sm_toolchain:
	@if [ -z "$(MCORE_TOOLCHAIN_URL)" ]; then
		echo "[ERROR] mcore_toolchain url undefined in configs/sdk.yml"
		exit 1
	fi
	if [ -d $(MCORE_TOOLCHAIN_DIR) ]; then
		echo "[INFO] M core toolchain already installed: $(MCORE_TOOLCHAIN_DIR)" $(LOG_MUTE)
		exit 0
	fi
	$(call fbprint_b,"imx_sm toolchain")
	$(call dl_by_wget,mcore_toolchain,$(MCORE_TOOLCHAIN_TARBALL))
	echo "[INFO] Extracting M core toolchain to /usr"
	tar -xf $(FBDIR)/dl/$(MCORE_TOOLCHAIN_TARBALL) -C /usr
	$(call fbprint_d,"imx_sm toolchain")


imx_sm: imx_sm_toolchain
	@$(call download_repo,imx_sm,bsp)
	$(call patch_apply,imx_sm,bsp)
	$(call fbprint_b,"imx_sm")
	PATH=$(MCORE_TOOLCHAIN_DIR)/bin:$(PATH) $(MAKE) V=1 SM_CROSS_COMPILE=arm-none-eabi- config=mx95evk -C $(BSPDIR)/imx_sm clean $(LOG_MUTE)
	PATH=$(MCORE_TOOLCHAIN_DIR)/bin:$(PATH) $(MAKE) V=1 SM_CROSS_COMPILE=arm-none-eabi- config=mx95evk M=2 -C $(BSPDIR)/imx_sm $(LOG_MUTE)
	$(call fbprint_d,"imx_sm")
