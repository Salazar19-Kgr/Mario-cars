Unicode true
Icon "icono.ico"
UninstallIcon "icono.ico"
Name "CUMBRE KART"
OutFile "..\builds\windows\KrytonKartRacing-Setup.exe"
InstallDir "$PROGRAMFILES64\KRYTON\Cumbre Kart"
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
  CreateShortcut "$DESKTOP\CUMBRE KART.lnk" "$INSTDIR\KrytonKartRacing.exe"
  CreateDirectory "$SMPROGRAMS\KRYTON"
  CreateShortcut "$SMPROGRAMS\KRYTON\CUMBRE KART.lnk" "$INSTDIR\KrytonKartRacing.exe"
  WriteRegStr HKLM "${UNKEY}" "DisplayName" "CUMBRE KART"
  WriteRegStr HKLM "${UNKEY}" "Publisher" "KRYTON PLATFORM"
  WriteRegStr HKLM "${UNKEY}" "DisplayVersion" "0.9.2"
  WriteRegStr HKLM "${UNKEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
SectionEnd

Section "Uninstall"
  SetShellVarContext all
  Delete "$INSTDIR\KrytonKartRacing.exe"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\CUMBRE KART.lnk"
  Delete "$SMPROGRAMS\KRYTON\CUMBRE KART.lnk"
  RMDir "$SMPROGRAMS\KRYTON"
  DeleteRegKey HKLM "${UNKEY}"
SectionEnd
