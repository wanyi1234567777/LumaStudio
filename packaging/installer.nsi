Unicode true
!include "MUI2.nsh"
!include "x64.nsh"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\LumaStudio"
Name "Luma Studio"
OutFile "${OUTPUT}"
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\Luma Studio"
InstallDirRegKey HKCU "${KEY}" "InstallLocation"
SetCompressor /SOLID zlib
VIProductVersion "${NUMERIC}"
VIAddVersionKey "ProductName" "Luma Studio"
VIAddVersionKey "FileDescription" "Luma Studio Setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "Copyright (c) 2026 wanyi1234567777"
!define MUI_ICON "..\assets\brand\Luma.ico"
!define MUI_UNICON "..\assets\brand\Luma.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\LumaStudio.exe"
!define MUI_LANGDLL_ALWAYSSHOW
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "English"
Function .onInit
 StrCpy $LANGUAGE 2052
 IfSilent languageDone
 !insertmacro MUI_LANGDLL_DISPLAY
 languageDone:
 ${IfNot} ${RunningX64}
   Abort
 ${EndIf}
FunctionEnd
Section
 SetShellVarContext current
 ReadRegStr $0 HKCU "${KEY}" "InstallLocation"
 StrCmp $0 "$INSTDIR" install
 IfFileExists "$INSTDIR\*.*" 0 install
 MessageBox MB_ICONSTOP "请选择一个空文件夹。Please choose an empty folder." /SD IDOK
 SetErrorLevel 2
 Abort
 install:
 SetOutPath "$INSTDIR"
 File /r "${PAYLOAD}\*.*"
 WriteUninstaller "$INSTDIR\Uninstall.exe"
 CreateShortcut "$DESKTOP\Luma Studio.lnk" "$INSTDIR\LumaStudio.exe"
 CreateShortcut "$SMPROGRAMS\Luma Studio.lnk" "$INSTDIR\LumaStudio.exe"
 WriteRegStr HKCU "${KEY}" "DisplayName" "Luma Studio"
 WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
 WriteRegStr HKCU "${KEY}" "Publisher" "wanyi1234567777"
 WriteRegStr HKCU "${KEY}" "URLInfoAbout" "https://wanyi1234567777.github.io/LumaStudio/"
 WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\LumaStudio.exe"
 WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
 WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
 WriteRegDWORD HKCU "${KEY}" "NoModify" 1
 WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
 WriteRegDWORD HKCU "${KEY}" "Language" $LANGUAGE
SectionEnd
Function un.onInit
 ReadRegDWORD $LANGUAGE HKCU "${KEY}" "Language"
FunctionEnd
Section "Uninstall"
 SetShellVarContext current
 !include "${REMOVE}"
 Delete "$INSTDIR\Uninstall.exe"
 RMDir "$INSTDIR"
 ReadRegStr $0 HKCU "${KEY}" "InstallLocation"
 StrCmp $0 "$INSTDIR" 0 done
 Delete "$DESKTOP\Luma Studio.lnk"
 Delete "$SMPROGRAMS\Luma Studio.lnk"
 DeleteRegKey HKCU "${KEY}"
 done:
SectionEnd
