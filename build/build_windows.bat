@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"
title Moss Framework - Build

rem ======================================================================
rem  Moss Framework - Windows build script
rem
rem  Double-click for an interactive menu, or pass options:
rem    build_windows.bat [debug|release|relwithdebinfo|minsizerel]
rem                      [opengl|vulkan|d3d12]
rem                      [static|shared]
rem                      [autosimd|nosimd|sse2|sse42|avx|avx2|avx512]
rem                      [examples] [tests] [clean]
rem
rem  Example: build_windows.bat release d3d12 shared avx2 examples
rem ======================================================================

rem ---- CMake option names: edit these to match Moss's CMakeLists.txt ----
set "OPT_RENDERER=MOSS_RENDERER"
set "OPT_SHARED=MOSS_BUILD_SHARED"
set "OPT_SIMD=MOSS_SIMD"
set "OPT_EXAMPLES=MOSS_BUILD_EXAMPLES"
set "OPT_TESTS=MOSS_BUILD_TESTS"

rem ---- Defaults ----
set "CONFIG=Release"
set "RENDERER=OpenGL"
set "SHARED=OFF"
set "SIMD=Auto"
set "EXAMPLES=OFF"
set "TESTS=OFF"
set "CLEAN=0"
set "INTERACTIVE=1"

where cmake >nul 2>&1
if errorlevel 1 (
    echo [ERROR] CMake was not found.
    echo         Install it from https://cmake.org/download/ and tick "Add CMake to PATH".
    pause
    exit /b 1
)

if not "%~1"=="" (
    set "INTERACTIVE=0"
    goto :parse_args
)
goto :menu

:parse_args
if "%~1"=="" goto :build
set "A=%~1"
if /i "%A%"=="debug"          set "CONFIG=Debug"
if /i "%A%"=="release"        set "CONFIG=Release"
if /i "%A%"=="relwithdebinfo" set "CONFIG=RelWithDebInfo"
if /i "%A%"=="minsizerel"     set "CONFIG=MinSizeRel"
if /i "%A%"=="opengl"         set "RENDERER=OpenGL"
if /i "%A%"=="vulkan"         set "RENDERER=Vulkan"
if /i "%A%"=="d3d12"          set "RENDERER=D3D12"
if /i "%A%"=="static"         set "SHARED=OFF"
if /i "%A%"=="shared"         set "SHARED=ON"
if /i "%A%"=="autosimd"       set "SIMD=Auto"
if /i "%A%"=="nosimd"         set "SIMD=None"
if /i "%A%"=="sse2"           set "SIMD=SSE2"
if /i "%A%"=="sse42"          set "SIMD=SSE4_2"
if /i "%A%"=="avx"            set "SIMD=AVX"
if /i "%A%"=="avx2"           set "SIMD=AVX2"
if /i "%A%"=="avx512"         set "SIMD=AVX512"
if /i "%A%"=="examples"       set "EXAMPLES=ON"
if /i "%A%"=="tests"          set "TESTS=ON"
if /i "%A%"=="clean"          set "CLEAN=1"
shift
goto :parse_args

:menu
cls
echo ============================================
echo   Moss Framework - Windows Build
echo ============================================
echo.
echo  Build type:
echo    [1] Debug
echo    [2] Release
echo    [3] RelWithDebInfo
echo    [4] MinSizeRel
choice /c 1234 /n /m "Select build type: "
set "I=%errorlevel%"
if "%I%"=="1" set "CONFIG=Debug"
if "%I%"=="2" set "CONFIG=Release"
if "%I%"=="3" set "CONFIG=RelWithDebInfo"
if "%I%"=="4" set "CONFIG=MinSizeRel"

echo.
echo  Renderer backend:
echo    [1] OpenGL
echo    [2] Vulkan
echo    [3] DirectX 12
choice /c 123 /n /m "Select renderer: "
set "I=%errorlevel%"
if "%I%"=="1" set "RENDERER=OpenGL"
if "%I%"=="2" set "RENDERER=Vulkan"
if "%I%"=="3" set "RENDERER=D3D12"

echo.
echo  Library type:
echo    [1] Static
echo    [2] Shared (DLL)
choice /c 12 /n /m "Select library type: "
if errorlevel 2 (set "SHARED=ON") else (set "SHARED=OFF")

echo.
echo  SIMD instruction set (x64):
echo    [1] Auto     - safe baseline (SSE2), runs on any x64 CPU
echo    [2] None     - scalar code paths only
echo    [3] SSE2
echo    [4] SSE4.2
echo    [5] AVX
echo    [6] AVX2     - includes FMA, needs a 2013+ CPU (Haswell / Zen)
echo    [7] AVX-512  - only newer Intel and AMD Zen 4+ CPUs
choice /c 1234567 /n /m "Select SIMD level: "
set "I=%errorlevel%"
if "%I%"=="1" set "SIMD=Auto"
if "%I%"=="2" set "SIMD=None"
if "%I%"=="3" set "SIMD=SSE2"
if "%I%"=="4" set "SIMD=SSE4_2"
if "%I%"=="5" set "SIMD=AVX"
if "%I%"=="6" set "SIMD=AVX2"
if "%I%"=="7" set "SIMD=AVX512"

echo.
choice /c yn /n /m "Build examples? [Y/N]: "
if errorlevel 2 (set "EXAMPLES=OFF") else (set "EXAMPLES=ON")

choice /c yn /n /m "Build tests? [Y/N]: "
if errorlevel 2 (set "TESTS=OFF") else (set "TESTS=ON")

choice /c yn /n /m "Clean build (delete old build folder first)? [Y/N]: "
if errorlevel 2 (set "CLEAN=0") else (set "CLEAN=1")

:build
set "BUILD_DIR=build\windows-%RENDERER%-%SIMD%"

echo.
echo ============================================
echo   Config:   %CONFIG%
echo   Renderer: %RENDERER%
echo   Shared:   %SHARED%
echo   SIMD:     %SIMD%
echo   Examples: %EXAMPLES%
echo   Tests:    %TESTS%
echo   Output:   %BUILD_DIR%
echo ============================================
echo.

if "%CLEAN%"=="1" (
    if exist "%BUILD_DIR%" (
        echo Cleaning %BUILD_DIR% ...
        rmdir /s /q "%BUILD_DIR%"
    )
)

echo [1/2] Configuring...
cmake -S .. -B "%BUILD_DIR%" -A x64 ^
    -D%OPT_RENDERER%=%RENDERER% ^
    -D%OPT_SHARED%=%SHARED% ^
    -D%OPT_SIMD%=%SIMD% ^
    -D%OPT_EXAMPLES%=%EXAMPLES% ^
    -D%OPT_TESTS%=%TESTS%
if errorlevel 1 goto :fail

echo.
echo [2/2] Building (%CONFIG%)...
cmake -S .. -B "%BUILD_DIR%"
cmake --build "%BUILD_DIR%" --config %CONFIG% --parallel
if errorlevel 1 goto :fail

echo.
echo [OK] Build finished. Output is in: %BUILD_DIR%\%CONFIG%
if "%INTERACTIVE%"=="1" pause
exit /b 0

:fail
echo.
echo [FAILED] The build did not complete. Scroll up for the first error.
echo          Make sure Visual Studio 2022 (Desktop development with C++) is installed.
if "%INTERACTIVE%"=="1" pause
exit /b 1
