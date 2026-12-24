Unicode true
Name "KRYTON KART RACING"
OutFile "..\builds\windows\KrytonKartRacing-Setup.exe"
InstallDir "$PROGRAMFILES64\KRYTON\Kart Racing"
RequestExecutionLevel admin
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\KrytonKartRacing"

Page directory
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Section "Juego"
  SetShellVarContext all
  SetOutPath "$INSTDIR"
  File "..\builds\windows\KrytonKartRacing.exe"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$DESKTOP\KRYTON KART RACING.lnk" "$INSTDIR\KrytonKartRacing.exe"
  CreateDirectory "$SMPROGRAMS\KRYTON"
  CreateShortcut "$SMPROGRAMS\KRYTON\KRYTON KART RACING.lnk" "$INSTDIR\KrytonKartRacing.exe"
  WriteRegStr HKLM "${UNKEY}" "DisplayName" "KRYTON KART RACING"
  WriteRegStr HKLM "${UNKEY}" "Publisher" "KRYTON ECOSYSTEM"
  WriteRegStr HKLM "${UNKEY}" "DisplayVersion" "0.1.0"
  WriteRegStr HKLM "${UNKEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
SectionEnd

Section "Uninstall"
  SetShellVarContext all
  Delete "$INSTDIR\KrytonKartRacing.exe"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\KRYTON KART RACING.lnk"
  Delete "$SMPROGRAMS\KRYTON\KRYTON KART RACING.lnk"
  RMDir "$SMPROGRAMS\KRYTON"
  DeleteRegKey HKLM "${UNKEY}"
SectionEnd
