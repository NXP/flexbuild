#!/usr/bin/env python3
import os
import sys
from kconfiglib import Kconfig

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from board_conf import get_board_value


def die(msg):
    print(f"ERROR: {msg}", file=sys.stderr)
    sys.exit(1)



if len(sys.argv) != 3:
    die("usage: gen_defconfig.py <Kconfig> <board-name>")

kconfig_path = sys.argv[1]
board = sys.argv[2]

soc = get_board_value(board, "kconfig_soc")
if not soc:
    die(f"Board '{board}' not found or does not define kconfig_soc")

kconf = Kconfig(kconfig_path)

sym = kconf.syms.get(soc)
if not sym:
    die(f"{soc} not found in Kconfig")

sym.set_value(2)   # y

kconf.write_config(".config")

print(f"Generated .config for board '{board}' ({soc}=y)")
