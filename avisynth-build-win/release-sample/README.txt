release-sample  --  Origin folder for copy-only DLLs
======================================================

This folder provides DLLs that are NOT rebuilt by build_release.bat
but are still included in the release package.

Populate it by copying the relevant files from your previous release
before running build_release.bat.


Expected folder structure
--------------------------

release-sample\
  x86\
    plugins\
      DirectShowSource.dll          (32-bit, copy-only)
  x64\
    plugins\
      DirectShowSource.dll          (64-bit, copy-only)


Notes
-----
- ImageSeq.dll and TimeStretch.dll in the plugins\ folders ARE
  freshly built by the script (ENABLE_PLUGINS=on).
- The XP and Windows 7 variants (and their imageseq-xp-legacy\
  bundle) have been removed: the builds are Windows 10/11 only.
