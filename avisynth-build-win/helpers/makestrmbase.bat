@echo off
rem ===========================================================================
rem  makestrmbase.bat - builds the DirectShow base classes (strmbase.lib), needed by the
rem  DirectShowSource plugin, from the Windows SDK 7.1 samples, with the v143 toolset.
rem
rem  One v143 build serves all MSVC builds (v145, ClangCL): a static library from an
rem  older MSVC toolset links into a newer one.
rem
rem  Source : %BASECLASSES_SRC% (Windows SDK 7.1 samples, read only; copied to a work folder)
rem  Work   : %WORK%
rem  Output : %OUT%\x86\strmbase.lib, %OUT%\x64\strmbase.lib  (+ the headers in %OUT%\include)
rem
rem  Needs Visual Studio (2026 or 2022) with the v143 C++ build tools.
rem  Usage  : makestrmbase.bat
rem ===========================================================================
setlocal EnableExtensions

set "BASECLASSES_SRC=C:\Program Files\Microsoft SDKs\Windows\v7.1\Samples\multimedia\directshow\baseclasses"
set "WORK=C:\avsplus-build-deps\baseclasses"
set "OUT=C:\avsplus_build_deps\strmbase"

if not exist "%BASECLASSES_SRC%\BaseClasses.vcxproj" (
  echo ERROR: base classes sources not found: %BASECLASSES_SRC%
  exit /b 1
)

rem --- MSBuild of the newest Visual Studio with the C++ tools ---
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "VSDIR="
for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSDIR=%%i"
if not defined VSDIR (
  echo ERROR: Visual Studio with the C++ tools not found
  exit /b 1
)
set "MSBUILD=%VSDIR%\MSBuild\Current\Bin\MSBuild.exe"

rem --- fresh copy of the sources (without the old build outputs) ---
if exist "%WORK%" rmdir /s /q "%WORK%"
mkdir "%WORK%"
copy /y "%BASECLASSES_SRC%\*.cpp" "%WORK%\" > nul
copy /y "%BASECLASSES_SRC%\*.h" "%WORK%\" > nul
copy /y "%BASECLASSES_SRC%\BaseClasses.vcxproj" "%WORK%\" > nul
copy /y "%BASECLASSES_SRC%\BaseClasses.vcxproj.filters" "%WORK%\" > nul

for %%P in (Win32 x64) do (
  echo === strmbase Release_MBCS %%P, v143 ===
  "%MSBUILD%" "%WORK%\BaseClasses.vcxproj" /nologo /v:minimal /m ^
    /p:Configuration=Release_MBCS /p:Platform=%%P /p:PlatformToolset=v143 /p:TargetName=strmbase ^
    /p:OutDir="%WORK%\out\%%P\\" /p:IntDir="%WORK%\obj\%%P\\"
  if errorlevel 1 (
    echo ERROR: strmbase build failed for %%P
    exit /b 1
  )
)

if not exist "%OUT%\x86" mkdir "%OUT%\x86"
if not exist "%OUT%\x64" mkdir "%OUT%\x64"
if not exist "%OUT%\include" mkdir "%OUT%\include"
copy /y "%WORK%\out\Win32\strmbase.lib" "%OUT%\x86\" > nul || exit /b 1
copy /y "%WORK%\out\x64\strmbase.lib" "%OUT%\x64\" > nul || exit /b 1
copy /y "%WORK%\*.h" "%OUT%\include\" > nul

echo strmbase.lib ready: %OUT%\x86, %OUT%\x64 (headers: %OUT%\include)
endlocal
