; ParthLauncher – Windows telepítő (NSIS 3)
;
; Mit csinál?
;   - A ParthLauncher.exe-t a felhasználó saját programmappájába teszi
;     (%LOCALAPPDATA%\Programs\ParthLauncher) — így NEM kell rendszergazda,
;     és nem ugrik fel a UAC-ablak.
;   - Start menü és (kérésre) asztali parancsikont készít.
;   - Bejegyzi a Programok és szolgáltatások közé, és ír egy eltávolítót.
;   - Eltávolításkor kérdés nélkül törli az indító által letöltött játékokat (csak azokat a mappákat,
;     amelyekben ott az indító marker-fájlja) és az indító által készített asztali parancsikonokat.
;     A mentések (%APPDATA%\Godot\app_userdata\…) megmaradnak.
;
; Fordítás (a kiadás-munkafolyamat ezt futtatja Linuxon is):
;   makensis -DVERZIO=1.4 -DFORRAS=build/launcher/ParthLauncher.exe parthlauncher.nsi

Unicode true

!ifndef VERZIO
  !define VERZIO "1.0"
!endif
!ifndef FORRAS
  !define FORRAS "..\..\build\launcher\ParthLauncher.exe"
!endif
!ifndef KIMENET
  !define KIMENET "ParthLauncher-Setup.exe"
!endif

!define NEV      "ParthLauncher"
!define CEG      "Parthenon"
!define KULCS    "Software\Microsoft\Windows\CurrentVersion\Uninstall\ParthLauncher"

Name "${NEV} ${VERZIO}"
OutFile "${KIMENET}"
InstallDir "$LOCALAPPDATA\Programs\${NEV}"
InstallDirRegKey HKCU "Software\${NEV}" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
ShowInstDetails show
ShowUninstDetails show
BrandingText "${NEV} ${VERZIO}"

!include "MUI2.nsh"

!define MUI_ABORTWARNING
!define MUI_ICON "ikon.ico"
!define MUI_UNICON "ikon.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\ParthLauncher.exe"
!define MUI_FINISHPAGE_RUN_TEXT "A ParthLauncher indítása"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "Hungarian"
!insertmacro MUI_LANGUAGE "English"

Section "ParthLauncher" SecFo
  SectionIn RO
  SetOutPath "$INSTDIR"
  File "/oname=ParthLauncher.exe" "${FORRAS}"

  ; Start menü és asztal
  CreateDirectory "$SMPROGRAMS\${NEV}"
  CreateShortCut "$SMPROGRAMS\${NEV}\${NEV}.lnk" "$INSTDIR\ParthLauncher.exe"
  CreateShortCut "$DESKTOP\${NEV}.lnk" "$INSTDIR\ParthLauncher.exe"

  ; Eltávolító és a Programok listája
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\${NEV}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${KULCS}" "DisplayName"     "${NEV} — Birodalom és Heptarchia indító"
  WriteRegStr HKCU "${KULCS}" "DisplayVersion"  "${VERZIO}"
  WriteRegStr HKCU "${KULCS}" "Publisher"       "${CEG}"
  WriteRegStr HKCU "${KULCS}" "DisplayIcon"     "$INSTDIR\ParthLauncher.exe"
  WriteRegStr HKCU "${KULCS}" "UninstallString" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "${KULCS}" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKCU "${KULCS}" "NoModify" 1
  WriteRegDWORD HKCU "${KULCS}" "NoRepair" 1
SectionEnd

; Egy játék mappája – csak ha az indító hozta létre (benne a marker-fájl). A .uj / .regi egy félbeszakadt
; frissítés maradványa (a launcher.gd _install-ja így cseréli a telepítést).
!macro TorolJatek MAPPA MARKER
  IfFileExists "$INSTDIR\${MAPPA}\${MARKER}" 0 +2
    RMDir /r "$INSTDIR\${MAPPA}"
  IfFileExists "$INSTDIR\${MAPPA}.uj\${MARKER}" 0 +2
    RMDir /r "$INSTDIR\${MAPPA}.uj"
  IfFileExists "$INSTDIR\${MAPPA}.regi\${MARKER}" 0 +2
    RMDir /r "$INSTDIR\${MAPPA}.regi"
!macroend

Section "Uninstall"
  ; Az asztali parancsikonok: a launcher a játékok .exe-jére tesz egyet-egyet az asztalra, a játék nevével
  ; („Birodalom.lnk”, „Kard és Mágia.lnk”, „Állati Balhé.lnk” … – lásd launcher.gd _parancsikon_futtat).
  ; Csak azt töröljük, amelyik az indító mappájában lévő programra mutat – a játékos más, azonos nevű
  ; parancsikonját nem. Az asztal helyét a Windows adja meg (OneDrive-os asztalnál is jó). Az indító
  ; mappáját környezeti változóban adjuk át, így aposztróf vagy ékezet sem rontja el a parancsot.
  System::Call 'Kernel32::SetEnvironmentVariable(t "PARTH_INDITO", t "$INSTDIR")i'
  nsExec::Exec `powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -Command "$$i = $$env:PARTH_INDITO.TrimEnd('\') + '\'; $$w = New-Object -ComObject WScript.Shell; Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Desktop')) -Filter *.lnk | ForEach-Object { $$t = $$w.CreateShortcut($$_.FullName).TargetPath; if ($$t -and $$t.StartsWith($$i, [StringComparison]::OrdinalIgnoreCase)) { Remove-Item -LiteralPath $$_.FullName -Force } }"`
  Pop $0

  Delete "$INSTDIR\ParthLauncher.exe"
  Delete "$INSTDIR\Uninstall.exe"

  ; A letöltött játékok az indító mellett laknak; csak azt a mappát
  ; bántjuk, amit maga az indító hozott létre (marker-fájl jelzi).
  ; A lista a launcher.gd GAMES táblájának "dir" és "marker" mezőiből (új játéknál ide is fel kell venni).
  !insertmacro TorolJatek "Birodalom"      "birodalom_launcher.marker"
  !insertmacro TorolJatek "Heptarchia"     "heptarchia_launcher.marker"
  !insertmacro TorolJatek "KardEsMagia"    "kard_es_magia_launcher.marker"
  !insertmacro TorolJatek "AllatiBalhe"    "tollas_vegzet_launcher.marker"
  !insertmacro TorolJatek "TollasVegzet"   "tollas_vegzet_launcher.marker"
  !insertmacro TorolJatek "Ebenkarika"     "ebenkarika_launcher.marker"
  !insertmacro TorolJatek "RumosKocka"     "rumos_kocka_launcher.marker"
  !insertmacro TorolJatek "Rubicon"        "rubicon_launcher.marker"
  !insertmacro TorolJatek "EgiFosztogatok" "egi_fosztogatok_launcher.marker"
  !insertmacro TorolJatek "MerjukMeg"      "merjuk_meg_launcher.marker"
  !insertmacro TorolJatek "Antiquitas"     "antiquitas_launcher.marker"
  !insertmacro TorolJatek "Saecula"        "saecula_launcher.marker"
  !insertmacro TorolJatek "Templomos"      "templomos_launcher.marker"
  !insertmacro TorolJatek "ParthAI"        "parthai_launcher.marker"

  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${NEV}\${NEV}.lnk"
  RMDir  "$SMPROGRAMS\${NEV}"
  Delete "$DESKTOP\${NEV}.lnk"
  DeleteRegKey HKCU "${KULCS}"
  DeleteRegKey HKCU "Software\${NEV}"
SectionEnd
