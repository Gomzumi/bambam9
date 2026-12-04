@echo off
setlocal

rem -----------------------------------------------------------------------
rem  Build SoundTouch static libs for use with AviSynth+ TimeStretch plugin
rem  Produces these variants (Windows 10/11; the XP builds have been removed):
rem    v145     x86  ->  C:\avsplus_build_deps\v145-x86-32\lib\SoundTouch.lib
rem    v145     x64  ->  C:\avsplus_build_deps\v145-x86-64\lib\SoundTouch.lib
rem    MinGW  ARM64  ->  C:\avsplus_build_deps\mingw-arm64\lib\libSoundTouch.a
rem                       (Windows on ARM64, cross-compiled with
rem                        llvm-mingw -- see LLVM_MINGW_ROOT below)
rem    macOS  arm64  ->  C:\avsplus_build_deps\macos-arm64\lib\libSoundTouch.a
rem    macOS x86_64  ->  C:\avsplus_build_deps\macos-x86_64\lib\libSoundTouch.a
rem                       (cross-compiled, only when MACOS_SDK exists)
rem -----------------------------------------------------------------------

set SOURCE_ROOT=C:\avsplus-build-deps\soundtouch
set BUILD_ROOT=C:\avsplus-build-deps\soundtouch-build
set INST_V145_X86=C:\avsplus_build_deps\v145-x86-32
set INST_V145_X64=C:\avsplus_build_deps\v145-x86-64
set INST_ARM64=C:\avsplus_build_deps\mingw-arm64
set LLVM_MINGW_ROOT=C:\avsplus_build_deps\llvm-mingw-20261202-ucrt-x86_64
set TOOLCHAIN_FILE=%~dp0..\toolchains\llvm-mingw-aarch64.cmake
set INST_MACOS=C:\avsplus_build_deps\macos
set MACOS_SDK=C:\avsplus_build_deps\MacOSX27.2.sdk
set BUILD_JOBS=8

rem --- Clone if not already present ---
if not exist "%SOURCE_ROOT%\.git" (
    git clone https://codeberg.org/soundtouch/soundtouch "%SOURCE_ROOT%"
    if errorlevel 1 goto :error
) else (
    echo SoundTouch source already present, skipping clone.
)

rem -----------------------------------------------------------------------
rem  BUILD 1/3 -- v145  x86
rem -----------------------------------------------------------------------
echo.
echo [1/3] SoundTouch  v145  Win32...
set BLD=%BUILD_ROOT%\v145-x86
if exist "%BLD%" rmdir /s /q "%BLD%" 2>nul
mkdir "%BLD%"
cmake -S "%SOURCE_ROOT%" -B "%BLD%" ^
  -G "Visual Studio 18 2026" -A Win32 -T "v145" ^
  -DCMAKE_INSTALL_PREFIX="%INST_V145_X86%" ^
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5
if errorlevel 1 goto :error
cmake --build "%BLD%" --config Release -j %BUILD_JOBS% --target install
if errorlevel 1 goto :error

rem -----------------------------------------------------------------------
rem  BUILD 2/3 -- v145  x64
rem -----------------------------------------------------------------------
echo.
echo [2/3] SoundTouch  v145  x64...
set BLD=%BUILD_ROOT%\v145-x64
if exist "%BLD%" rmdir /s /q "%BLD%" 2>nul
mkdir "%BLD%"
cmake -S "%SOURCE_ROOT%" -B "%BLD%" ^
  -G "Visual Studio 18 2026" -A x64 -T "v145" ^
  -DCMAKE_INSTALL_PREFIX="%INST_V145_X64%" ^
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5
if errorlevel 1 goto :error
cmake --build "%BLD%" --config Release -j %BUILD_JOBS% --target install
if errorlevel 1 goto :error

rem -----------------------------------------------------------------------
rem  BUILD 3/3 -- MinGW  ARM64 (Windows on ARM64, aarch64)
rem
rem  Cross-compiled on the x86_64 host with llvm-mingw.  Needs the
rem  Ninja generator -- the Visual Studio generator cannot
rem  cross-compile with a different compiler.
rem
rem  Two switches are needed:
rem    CMAKE_POLICY_VERSION_MINIMUM -- SoundTouch's CMakeLists.txt still
rem      says cmake_minimum_required(VERSION 3.1), which CMake 4.x
rem      refuses without this
rem    SOUNDSTRETCH=OFF -- the soundstretch command line utility is a
rem      GUI application for the MinGW build (it wants WinMain), and
rem      AviSynth+ needs only the static library
rem -----------------------------------------------------------------------
echo.
echo [3/3] SoundTouch  MinGW  ARM64 (aarch64)...
set BLD=%BUILD_ROOT%\mingw-arm64
if exist "%BLD%" rmdir /s /q "%BLD%" 2>nul
mkdir "%BLD%"
cmake -S "%SOURCE_ROOT%" -B "%BLD%" ^
  -G Ninja ^
  -DCMAKE_TOOLCHAIN_FILE="%TOOLCHAIN_FILE%" ^
  -DAVS_LLVM_MINGW_ROOT="%LLVM_MINGW_ROOT%" ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_INSTALL_PREFIX="%INST_ARM64%" ^
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5 ^
  -DSOUNDSTRETCH=OFF
if errorlevel 1 goto :error
cmake --build "%BLD%" -j %BUILD_JOBS% --target install
if errorlevel 1 goto :error

rem -----------------------------------------------------------------------
rem  macOS arm64 and x86_64 (cross-compiled, toolchains\clang-macos-*.cmake)
rem
rem  Only when Apple's SDK has been extracted (see the "Cross-compiling for
rem  macOS on Windows" docs); skipped otherwise.  The same two switches as
rem  for ARM64; static library (BUILD_SHARED_LIBS=OFF), linked into
rem  TimeStretch.
rem -----------------------------------------------------------------------
if not exist "%MACOS_SDK%\SDKSettings.json" (
    echo.
    echo [macOS] SoundTouch skipped: no Apple SDK at %MACOS_SDK%
    goto :after_macos
)
for %%A in (arm64 x86_64) do (
    echo.
    echo [macOS] SoundTouch  macOS %%A...
    if exist "%BUILD_ROOT%\macos-%%A" rmdir /s /q "%BUILD_ROOT%\macos-%%A" 2>nul
    cmake -S "%SOURCE_ROOT%" -B "%BUILD_ROOT%\macos-%%A" ^
      -G Ninja ^
      -DCMAKE_TOOLCHAIN_FILE="%~dp0..\toolchains\clang-macos-%%A.cmake" ^
      -DAVS_LLVM_MINGW_ROOT="%LLVM_MINGW_ROOT%" ^
      -DAVS_MACOS_SDK="%MACOS_SDK%" ^
      -DCMAKE_BUILD_TYPE=Release ^
      -DCMAKE_INSTALL_PREFIX="%INST_MACOS%-%%A" ^
      -DCMAKE_POLICY_VERSION_MINIMUM=3.5 ^
      -DSOUNDSTRETCH=OFF ^
      -DBUILD_SHARED_LIBS=OFF
    if errorlevel 1 goto :error
    cmake --build "%BUILD_ROOT%\macos-%%A" -j %BUILD_JOBS% --target install
    if errorlevel 1 goto :error
)
:after_macos

echo.
echo All SoundTouch builds complete.
echo.
echo  v145 x86: %INST_V145_X86%\lib\SoundTouch.lib
echo  v145 x64: %INST_V145_X64%\lib\SoundTouch.lib
echo  ARM64   : %INST_ARM64%\lib\libSoundTouch.a
echo  macOS   : %INST_MACOS%-arm64\lib\libSoundTouch.a, %INST_MACOS%-x86_64\lib\libSoundTouch.a
goto :eof

:error
echo.
echo *** BUILD FAILED ***
exit /b 1
