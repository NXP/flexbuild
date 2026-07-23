#!/usr/bin/env python3
"""
Board configuration accessor for the consolidated configs/board/machines.toml.

This replaces the per-machine configs/board/<machine>.conf files. Rather than
importing every variable of a machine up front, callers fetch just the single
value they need, where they need it. This keeps the tool simple and avoids
polluting the caller environment with the whole board table.

Python API:
    from board_conf import get_board_value
    val = get_board_value("ls1028ardb", "UBOOT_CONFIG")   # str, or "" if unset

Command-line interface:
    # Print a single variable value (empty string if not defined):
    board_conf.py --get <var> <machine> [--toml <path>]

    # List all known machine names:
    board_conf.py --list [--toml <path>]
"""

import os
import sys

try:
    import tomllib  # Python 3.11+
except ModuleNotFoundError:
    import tomli as tomllib  # Python 3.7-3.10


def default_toml_path():
    """Return the default path to machines.toml.

    Honors the FBDIR environment variable when set, otherwise resolves the
    path relative to this script (tools/ -> ../configs/board/machines.toml).
    """
    fbdir = os.environ.get("FBDIR")
    if fbdir:
        return os.path.join(fbdir, "configs", "board", "machines.toml")
    here = os.path.dirname(os.path.abspath(__file__))
    return os.path.normpath(os.path.join(here, "..", "configs", "board", "machines.toml"))


def _load_all(toml_path):
    with open(toml_path, "rb") as f:
        return tomllib.load(f)


def get_board_value(board, key, toml_path=None):
    """Return a single board variable value as a string, or "" if not defined."""
    toml_path = toml_path or default_toml_path()
    table = _load_all(toml_path).get(board)
    if table is None:
        return ""
    return str(table.get(key, ""))


def list_machines(toml_path=None):
    toml_path = toml_path or default_toml_path()
    return sorted(_load_all(toml_path).keys())


def _main(argv):
    toml_path = None
    mode = None
    var = None
    board = None

    args = list(argv)
    i = 0
    while i < len(args):
        arg = args[i]
        if arg == "--toml":
            i += 1
            toml_path = args[i]
        elif arg == "--list":
            mode = "list"
        elif arg == "--get":
            mode = "get"
            i += 1
            var = args[i]
        elif not arg.startswith("-"):
            board = arg
        else:
            print(f"ERROR: unknown argument '{arg}'", file=sys.stderr)
            return 2
        i += 1

    if mode == "list":
        for name in list_machines(toml_path):
            print(name)
        return 0

    if mode == "get" and board is not None:
        print(get_board_value(board, var, toml_path))
        return 0

    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(_main(sys.argv[1:]))
