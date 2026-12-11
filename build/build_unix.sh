#!/usr/bin/env bash
# ======================================================================
#  Moss Framework - macOS / Linux build script
#
#  Run with no arguments for an interactive menu, or pass options:
#    ./build_unix.sh [debug|release|relwithdebinfo|minsizerel]
#                    [opengl|vulkan|metal]
#                    [static|shared] [examples] [tests] [clean] [universal]
#
#  Example: ./build_unix.sh release metal shared examples
#
#  Normally you launch this through build_macos.command or build_linux.sh.
# ======================================================================
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

# ---- CMake option names: edit these to match Moss's CMakeLists.txt ----
OPT_RENDERER="MOSS_RENDERER"
OPT_SHARED="MOSS_BUILD_SHARED"
OPT_EXAMPLES="MOSS_BUILD_EXAMPLES"
OPT_TESTS="MOSS_BUILD_TESTS"

# ---- Platform ----
case "$(uname -s)" in
    Darwin) PLATFORM="macos"; RENDERERS=("Metal" "Vulkan" "OpenGL") ;;
    Linux)  PLATFORM="linux"; RENDERERS=("OpenGL" "Vulkan") ;;
    *) echo "[ERROR] Unsupported OS. Use build_windows.bat on Windows."; exit 1 ;;
esac

# ---- Defaults ----
CONFIG="Release"
RENDERER="${RENDERERS[0]}"
SHARED="OFF"
EXAMPLES="OFF"
TESTS="OFF"
CLEAN=0
UNIVERSAL=0
INTERACTIVE=1

pause_if_interactive() {
    if [[ "$INTERACTIVE" == "1" && -t 0 ]]; then
        read -rp "Press Enter to close..." _
    fi
}

if ! command -v cmake >/dev/null 2>&1; then
    echo "[ERROR] CMake was not found."
    if [[ "$PLATFORM" == "macos" ]]; then
        echo "        Install it with: brew install cmake"
    else
        echo "        Install it with your package manager, e.g. sudo apt install cmake"
    fi
    pause_if_interactive
    exit 1
fi

# ---- Menu helpers ----
CHOICE=""
choose() {  # choose "Prompt" default_index option1 option2 ...
    local prompt="$1" def="$2"; shift 2
    local opts=("$@") i ans
    echo
    echo "$prompt"
    for i in "${!opts[@]}"; do echo "  [$((i + 1))] ${opts[$i]}"; done
    while true; do
        read -rp "Choose [${def}]: " ans
        ans="${ans:-$def}"
        if [[ "$ans" =~ ^[0-9]+$ ]] && (( ans >= 1 && ans <= ${#opts[@]} )); then
            CHOICE="${opts[$((ans - 1))]}"
            return
        fi
        echo "Invalid choice, try again."
    done
}
yesno() {  # yesno "Question" -> returns 0 for yes
    local ans
    read -rp "$1 [y/N]: " ans
    [[ "$ans" =~ ^[Yy] ]]
}

if [[ $# -gt 0 ]]; then
    INTERACTIVE=0
    for arg in "$@"; do
        a="$(echo "$arg" | tr '[:upper:]' '[:lower:]')"
        case "$a" in
            debug)          CONFIG="Debug" ;;
            release)        CONFIG="Release" ;;
            relwithdebinfo) CONFIG="RelWithDebInfo" ;;
            minsizerel)     CONFIG="MinSizeRel" ;;
            opengl)         RENDERER="OpenGL" ;;
            vulkan)         RENDERER="Vulkan" ;;
            metal)
                if [[ "$PLATFORM" != "macos" ]]; then
                    echo "[ERROR] Metal is only available on macOS."; exit 1
                fi
                RENDERER="Metal" ;;
            static)         SHARED="OFF" ;;
            shared)         SHARED="ON" ;;
            examples)       EXAMPLES="ON" ;;
            tests)          TESTS="ON" ;;
            clean)          CLEAN=1 ;;
            universal)      UNIVERSAL=1 ;;
            *) echo "[WARN] Unknown option ignored: $arg" ;;
        esac
    done
else
    clear 2>/dev/null || true
    echo "============================================"
    echo "  Moss Framework - ${PLATFORM} Build"
    echo "============================================"

    choose "Build type:" 2 "Debug" "Release" "RelWithDebInfo" "MinSizeRel"
    CONFIG="$CHOICE"

    choose "Renderer backend:" 1 "${RENDERERS[@]}"
    RENDERER="$CHOICE"

    choose "Library type:" 1 "Static" "Shared"
    [[ "$CHOICE" == "Shared" ]] && SHARED="ON"

    echo
    yesno "Build examples?" && EXAMPLES="ON"
    yesno "Build tests?" && TESTS="ON"
    if [[ "$PLATFORM" == "macos" ]]; then
        yesno "Universal binary (arm64 + x86_64)?" && UNIVERSAL=1
    fi
    yesno "Clean build (delete old build folder first)?" && CLEAN=1
fi

BUILD_DIR="build/${PLATFORM}-${RENDERER}-${CONFIG}"

# Prefer Ninja when available (faster), otherwise CMake's default generator
GEN_ARGS=()
if command -v ninja >/dev/null 2>&1; then
    GEN_ARGS=(-G Ninja)
fi

EXTRA_ARGS=()
if [[ "$PLATFORM" == "macos" && "$UNIVERSAL" == "1" ]]; then
    EXTRA_ARGS=(-DCMAKE_OSX_ARCHITECTURES="arm64;x86_64")
fi

echo
echo "============================================"
echo "  Config:   $CONFIG"
echo "  Renderer: $RENDERER"
echo "  Shared:   $SHARED"
echo "  Examples: $EXAMPLES"
echo "  Tests:    $TESTS"
[[ "$UNIVERSAL" == "1" ]] && echo "  Arch:     universal (arm64 + x86_64)"
echo "  Output:   $BUILD_DIR"
echo "============================================"
echo

fail() {
    echo
    echo "[FAILED] The build did not complete. Scroll up for the first error."
    pause_if_interactive
    exit 1
}

if [[ "$CLEAN" == "1" && -d "$BUILD_DIR" ]]; then
    echo "Cleaning $BUILD_DIR ..."
    rm -rf "$BUILD_DIR"
fi

echo "[1/2] Configuring..."
cmake -S . -B "$BUILD_DIR" \
    ${GEN_ARGS[@]+"${GEN_ARGS[@]}"} \
    ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} \
    -DCMAKE_BUILD_TYPE="$CONFIG" \
    -D"$OPT_RENDERER"="$RENDERER" \
    -D"$OPT_SHARED"="$SHARED" \
    -D"$OPT_EXAMPLES"="$EXAMPLES" \
    -D"$OPT_TESTS"="$TESTS" || fail

echo
echo "[2/2] Building ($CONFIG)..."
cmake --build "$BUILD_DIR" --parallel || fail

echo
echo "[OK] Build finished. Output is in: $BUILD_DIR"
pause_if_interactive
