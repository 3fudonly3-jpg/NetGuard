#!/bin/sh
set -eu

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
ABI="${ABI:-arm64-v8a}"
LIB="${LIB:-}"
ADDR2LINE="${ADDR2LINE:-}"

usage() {
    echo "Usage: $(basename -- "$0") [-a <abi>] [-l <lib_path>] <address> [address ...]" >&2
    echo "  -a <abi>       Target ABI (default: arm64-v8a; e.g. armeabi-v7a, arm64-v8a, x86, x86_64)" >&2
    echo "  -l <lib_path>  Path to unstripped libnetguard.so" >&2
    exit 2
}

while getopts "a:l:h" opt; do
    case "$opt" in
        a) ABI="$OPTARG" ;;
        l) LIB="$OPTARG" ;;
        h) usage ;;
        *) usage ;;
    esac
done
shift $((OPTIND - 1))

if [ "$#" -eq 0 ]; then
    usage
fi

find_addr2line() {
    if [ -n "$ADDR2LINE" ]; then
        if [ -x "$ADDR2LINE" ] || command -v "$ADDR2LINE" >/dev/null 2>&1; then
            printf '%s\n' "$ADDR2LINE"
            return 0
        fi
        echo "Error: ADDR2LINE='$ADDR2LINE' is not executable." >&2
        return 1
    fi

    for ndk_dir in \
        "${ANDROID_NDK_HOME:-}" \
        "${ANDROID_NDK_ROOT:-}" \
        "${ANDROID_HOME:-}/ndk/"* \
        "${ANDROID_SDK_ROOT:-}/ndk/"*; do
        [ -d "$ndk_dir" ] || continue
        for candidate in "$ndk_dir"/toolchains/llvm/prebuilt/*/bin/llvm-addr2line; do
            if [ -x "$candidate" ]; then
                printf '%s\n' "$candidate"
                return 0
            fi
        done
    done

    for tool in llvm-addr2line addr2line; do
        if command -v "$tool" >/dev/null 2>&1; then
            command -v "$tool"
            return 0
        fi
    done

    return 1
}

find_lib() {
    if [ -n "$LIB" ]; then
        if [ -f "$LIB" ]; then
            printf '%s\n' "$LIB"
            return 0
        fi
        echo "Error: library not found at '$LIB'." >&2
        return 1
    fi

    for candidate in \
        "$REPO_ROOT"/app/build/intermediates/cxx/Debug/*/obj/"$ABI"/libnetguard.so \
        "$REPO_ROOT"/app/build/intermediates/cxx/RelWithDebInfo/*/obj/"$ABI"/libnetguard.so \
        "$REPO_ROOT"/app/build/intermediates/cmake/debug/obj/"$ABI"/libnetguard.so \
        "$REPO_ROOT"/app/build/intermediates/merged_native_libs/debug/out/lib/"$ABI"/libnetguard.so; do
        if [ -f "$candidate" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done

    return 1
}

if ! ADDR2LINE_BIN=$(find_addr2line); then
    if [ -z "$ADDR2LINE" ]; then
        echo "Error: could not find llvm-addr2line or addr2line. Set ANDROID_NDK_HOME or ADDR2LINE." >&2
    fi
    exit 1
fi

if ! LIB_PATH=$(find_lib); then
    if [ -z "$LIB" ]; then
        echo "Error: could not find libnetguard.so for ABI '$ABI'. Build the debug APK first or pass -l <path>." >&2
    fi
    exit 1
fi

exec "$ADDR2LINE_BIN" -C -f -e "$LIB_PATH" "$@"
