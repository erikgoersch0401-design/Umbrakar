; Inno Setup 6 Installer fuer Umbrakar: Hollow (eigenstaendige Windows-App ohne Godot)
; Erzeugt builds\windows\Umbrakar-Hollow-Setup.exe (Benutzer-Installation ohne Admin-Zwang).

#ifndef MyAppVersion
  #define MyAppVersion "0.53.1"
#endif
#ifndef MyAppFullVersion
  #define MyAppFullVersion "v0.53.1"
#endif
#ifndef MyAppCommit
  #define MyAppCommit "local"
#endif

[Setup]
AppId={{7B6E8C2F-9F13-4E91-9A25-54B12D0C8E44}
AppName=Umbrakar: Hollow
AppVersion={#MyAppFullVersion}
AppVerName=Umbrakar: Hollow {#MyAppFullVersion} ({#MyAppCommit})
AppPublisher=Umbrakar
AppPublisherURL=https://github.com/erikgoersch0401-design/Umbrakar
AppSupportURL=https://github.com/erikgoersch0401-design/Umbrakar/releases/tag/latest
AppUpdatesURL=https://github.com/erikgoersch0401-design/Umbrakar/releases/tag/latest
DefaultDirName={localappdata}\Programs\Umbrakar Hollow
DefaultGroupName=Umbrakar Hollow
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\builds\windows
OutputBaseFilename=Umbrakar-Hollow-Setup
Compression=lzma2/fast
SolidCompression=no
WizardStyle=modern
CloseApplications=force
RestartApplications=no
UninstallDisplayIcon={app}\Umbrakar-Hollow.exe
VersionInfoVersion={#MyAppVersion}.0
VersionInfoProductVersion={#MyAppVersion}.0
VersionInfoProductName=Umbrakar: Hollow
VersionInfoDescription=Umbrakar: Hollow {#MyAppFullVersion} Setup ({#MyAppCommit})

[Languages]
Name: "german"; MessagesFile: "compiler:Languages\German.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: checkedonce

[Files]
Source: "..\builds\windows\Umbrakar-Hollow.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build_info.json"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Umbrakar Hollow"; Filename: "{app}\Umbrakar-Hollow.exe"
Name: "{autodesktop}\Umbrakar Hollow"; Filename: "{app}\Umbrakar-Hollow.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Umbrakar-Hollow.exe"; Description: "Umbrakar: Hollow jetzt starten"; Flags: nowait postinstall skipifsilent
