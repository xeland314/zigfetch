#!/bin/sh
# Installer for zigfetch (Linux).
#
# Usage:
#   ./install.sh               Build (ReleaseSafe) and install to $PREFIX/bin
#   ./install.sh --uninstall   Remove $PREFIX/bin/zigfetch
#   ./install.sh --help        Show this help
#
# Environment:
#   PREFIX   Install prefix (default: $HOME/.local)
#   ZIG      Path to the zig executable (default: zig from PATH)

set -eu

BIN_NAME="zigfetch"
PREFIX="${PREFIX:-$HOME/.local}"
BIN_DIR="$PREFIX/bin"
TARGET="$BIN_DIR/$BIN_NAME"

# Run from the repository root (where this script lives).
SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

info() { printf '==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: ./install.sh [--uninstall | --help]

Builds zigfetch with 'zig build -Doptimize=ReleaseSafe' and installs the
binary to \$PREFIX/bin (currently: $BIN_DIR).

Options:
  --uninstall   Remove $TARGET
  -h, --help    Show this help

Environment variables:
  PREFIX   Install prefix (default: \$HOME/.local)
  ZIG      Path to the zig executable (default: 'zig' from PATH)

Examples:
  ./install.sh
  sudo env PREFIX=/usr/local ./install.sh
  ZIG=/opt/zig/zig ./install.sh
  ./install.sh --uninstall
EOF
}

# Fail with a clear message if we cannot write to the given directory.
check_writable() {
    dir=$1
    # Walk up to the first existing ancestor to see whether mkdir -p would work.
    probe=$dir
    while [ ! -d "$probe" ]; do
        probe=$(dirname -- "$probe")
    done
    if [ ! -w "$probe" ]; then
        die "no write permission for '$probe' (needed for '$dir').
       Use a different PREFIX (e.g. PREFIX=\$HOME/.local) or run with sudo:
         sudo env PREFIX=$PREFIX ./install.sh${2:+ $2}"
    fi
}

warn_path() {
    case ":${PATH:-}:" in
        *":$BIN_DIR:"*) ;;
        *)
            warn "'$BIN_DIR' is not in your PATH."
            printf '         Add it with, e.g.:\n' >&2
            printf '           echo '\''export PATH="%s:$PATH"'\'' >> ~/.profile\n' "$BIN_DIR" >&2
            ;;
    esac
}

do_install() {
    ZIG_BIN="${ZIG:-zig}"
    if ! command -v "$ZIG_BIN" >/dev/null 2>&1; then
        if [ -n "${ZIG:-}" ]; then
            die "ZIG is set to '$ZIG', but it is not an executable."
        fi
        die "zig not found in PATH.
       Install Zig 0.15.2 from https://ziglang.org/download/
       or point the ZIG variable at it: ZIG=/path/to/zig ./install.sh"
    fi

    check_writable "$BIN_DIR"

    info "Using zig: $ZIG_BIN ($("$ZIG_BIN" version 2>/dev/null || echo 'unknown version'))"
    info "Building $BIN_NAME (ReleaseSafe)..."
    (cd "$SCRIPT_DIR" && "$ZIG_BIN" build -Doptimize=ReleaseSafe) \
        || die "build failed."

    built="$SCRIPT_DIR/zig-out/bin/$BIN_NAME"
    [ -x "$built" ] || die "build finished but '$built' was not found."

    info "Installing to $TARGET"
    mkdir -p -- "$BIN_DIR"
    # Copy to a temp file first, then rename, so a running binary is not clobbered.
    tmp="$BIN_DIR/.$BIN_NAME.tmp.$$"
    cp -- "$built" "$tmp"
    chmod 755 -- "$tmp"
    mv -f -- "$tmp" "$TARGET"

    info "Installed $BIN_NAME successfully."
    warn_path
}

do_uninstall() {
    if [ ! -e "$TARGET" ]; then
        info "$TARGET is not installed; nothing to do."
        return 0
    fi
    check_writable "$BIN_DIR" "--uninstall"
    rm -f -- "$TARGET"
    info "Removed $TARGET"
}

case "${1:-}" in
    "")            do_install ;;
    --uninstall)   do_uninstall ;;
    -h|--help)     usage ;;
    *)             usage >&2; die "unknown option: $1" ;;
esac
