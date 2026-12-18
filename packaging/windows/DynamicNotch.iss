; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 gurmeetgupta22
;
; DynamicNotch for Windows 11's setup (Inno Setup 6.6 or newer): for you alone, no administrator, in your own programs
; folder; a Start menu entry, DynamicNotch in Settings → Apps → Installed apps, and DynamicNotch in your sign-in's Run list if you
; want it. In a signed release, beside DynamicNotch.exe goes DynamicNotch's identity package (DynamicNotch-identity.msix, signed with it, and
; the pictures its manifest names), which DynamicNotch registers as it starts so Windows lets it read notifications and
; calendars; the uninstaller takes it away (docs/platforms.md).
;
; Over an older DynamicNotch it updates in place: your settings stay where they are (%APPDATA%\DynamicNotch), a running DynamicNotch is
; closed as its own Quit closes it (wherever it runs from) and started again once the new one is in place. DynamicNotch's
; own Update runs it quietly (/VERYSILENT); `winget` does too.
;
; Built by the release workflow:
;   iscc /DVersion=<version> /DSource=<folder with DynamicNotch.exe> DynamicNotch.iss
; with /DIdentity=<DynamicNotch-identity.msix> when the release is signed (Windows registers no unsigned one),
; and, for the assistant's speech, /DWhisper=<dynamicnotch-whisper.exe> (without it, the assistant says it isn't installed);
; signed with /DSign and a sign tool named "DynamicNotch" (/SDynamicNotch=<command> $f): the uninstaller and the setup both.

#ifndef Version
  #error Pass the version: iscc /DVersion=1.8.0 ...
#endif
#ifndef Source
  #define Source "..\..\target\x86_64-pc-windows-msvc\release"
#endif
; Windows' version fields take four numbers: a test version's 1.9.0-beta.1 is 1.9.0.0.
#if Pos("-", Version) > 0
  #define Numbers Copy(Version, 1, Pos("-", Version) - 1) + ".0"
#else
  #define Numbers Version + ".0"
#endif
; DynamicNotch's id in Windows' list of installed apps: never changes, so each setup finds the one before it.
#define Id "6E7C2A0B-1E5D-4F0C-9B4B-1D8A2F3C7E51"

[Setup]
AppId={{{#Id}}
AppName=DynamicNotch
AppVersion={#Version}
AppVerName=DynamicNotch {#Version}
AppPublisher=gurmeetgupta22
AppPublisherURL=https://github.com/gurmeetgupta22/DynamicNotch
AppSupportURL=https://github.com/gurmeetgupta22/DynamicNotch/issues
AppUpdatesURL=https://github.com/gurmeetgupta22/DynamicNotch/releases
AppContact=https://github.com/gurmeetgupta22/DynamicNotch/issues
AppComments=The island at the top of the screen
AppCopyright=Copyright (C) 2026 gurmeetgupta22
DefaultDirName={localappdata}\Programs\DynamicNotch
DisableDirPage=yes
DisableProgramGroupPage=yes
; Nothing to choose before installing but whether DynamicNotch starts with Windows: that page's Next installs.
DisableReadyPage=yes
PrivilegesRequired=lowest
; x64 only (DynamicNotch isn't built for Arm yet; Windows on Arm runs it as x64).
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Windows 11 (build 22000) and newer; on older Windows, Setup says so ([Messages]) and stops.
MinVersion=10.0.22000
; One setup at a time.
SetupMutex=DynamicNotchSetup.gurmeetgupta22
; DynamicNotch is closed in PrepareToInstall below, not with AppMutex: its message can't be answered in a quiet update and
; comes before Setup could close DynamicNotch itself. What still holds a file then (an AI's hook waiting on DynamicNotch, its speech
; recognizer) is closed by Windows' Restart Manager, ended if it doesn't close. DynamicNotch is started again by [Run].
CloseApplications=force
RestartApplications=no
OutputDir=.
OutputBaseFilename=DynamicNotch-{#Version}-windows-x64-setup
Compression=lzma2/max
SolidCompression=yes
; Windows 11's look, light or dark as Windows is.
WizardStyle=modern dynamic
; DynamicNotch's logo at each scale Windows draws the wizard at (icons.py draws them).
WizardSmallImageFile=wizard\small-58.png,wizard\small-77.png,wizard\small-97.png,wizard\small-116.png,wizard\small-124.png,wizard\small-143.png,wizard\small-159.png
WizardImageFile=wizard\large-202.png,wizard\large-269.png,wizard\large-336.png,wizard\large-403.png,wizard\large-430.png,wizard\large-498.png,wizard\large-534.png
SetupIconFile=DynamicNotch.ico
; Settings → Apps → Installed apps: DynamicNotch, its icon, gurmeetgupta22, the version; its size Setup works out itself.
UninstallDisplayName=DynamicNotch
UninstallDisplayIcon={app}\DynamicNotch.exe
; The GPL asks no one to accept it to use DynamicNotch: shown, with no "I accept" to click.
InfoBeforeFile=..\..\LICENSE
; The setup's own Properties → Details.
VersionInfoVersion={#Numbers}
VersionInfoProductVersion={#Numbers}
VersionInfoTextVersion={#Version}
VersionInfoProductTextVersion={#Version}
VersionInfoCompany=gurmeetgupta22
VersionInfoCopyright=Copyright (C) 2026 gurmeetgupta22
VersionInfoDescription=DynamicNotch Setup
VersionInfoProductName=DynamicNotch
#ifdef Sign
; The release's signature (.github/workflows/release.yml): on the uninstaller as on the setup.
SignTool=DynamicNotch
#endif

[Messages]
WinVersionTooLowError=DynamicNotch needs Windows 11.
WizardInfoBefore=License
InfoBeforeLabel=DynamicNotch is free software: you may use, share and change it under the GNU General Public License, version 3 or later.
InfoBeforeClickLabel=There is nothing to accept. Click Next to go on.

[Tasks]
; On by default: DynamicNotch is part of the desktop (GNOME's starts with GNOME), and a Windows tray app is expected to be
; there after a restart. Asked on the first install only: later, DynamicNotch's own "Start with Windows" (its icon's menu,
; Settings) is yours, and an update never changes it.
Name: "startup"; Description: "Start DynamicNotch when you sign in to Windows"; Check: IsFirstInstall

[Files]
Source: "{#Source}\DynamicNotch.exe"; DestDir: "{app}"; Flags: ignoreversion
#ifdef Identity
; A signed release's identity package, and its pictures: its files are DynamicNotch's folder's (Windows shows them in its
; privacy settings).
Source: "{#Identity}"; DestDir: "{app}"; DestName: "DynamicNotch-identity.msix"; Flags: ignoreversion
Source: "identity\Assets\*.png"; DestDir: "{app}\Assets"; Flags: ignoreversion
#endif
#ifdef Whisper
; Speech to text for the assistant, beside DynamicNotch.exe (crates/dynamicnotch-whisper).
Source: "{#Whisper}"; DestDir: "{app}"; DestName: "dynamicnotch-whisper.exe"; Flags: ignoreversion
#endif
Source: "..\..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\..\gnome-extension\NOTICE-open-bot-avatar.txt"; DestDir: "{app}"; Flags: ignoreversion

[InstallDelete]
; From before DynamicNotch on Windows was set in Windows' own type: the licence of a font it no longer carries.
Type: files; Name: "{app}\Inter-LICENSE.txt"

[Icons]
Name: "{userprograms}\DynamicNotch"; Filename: "{app}\DynamicNotch.exe"; Comment: "The island at the top of the screen"

[Registry]
; As DynamicNotch's own "Start with Windows" sets it.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "DynamicNotch"; ValueData: """{app}\DynamicNotch.exe"""; Tasks: startup; Flags: uninsdeletevalue
; Turned off in Task Manager's Startup apps by an earlier install: on again, as just asked.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"; ValueType: none; ValueName: "DynamicNotch"; Tasks: startup; Flags: deletevalue dontcreatekey

[Run]
; Installed by hand: offered, on. Installed quietly (DynamicNotch's own Update, winget): started again only if a DynamicNotch was
; running, as it was closed for the install.
Filename: "{app}\DynamicNotch.exe"; Description: "Start DynamicNotch"; Flags: nowait postinstall skipifsilent runasoriginaluser
Filename: "{app}\DynamicNotch.exe"; Flags: nowait runasoriginaluser; Check: StartsQuietly

[UninstallRun]
; DynamicNotch closed first (CurUninstallStepChanged). Its identity package taken away while its folder is still there.
Filename: "{app}\DynamicNotch.exe"; Parameters: "--forget-identity"; Flags: runhidden waituntilterminated; RunOnceId: "ForgetIdentity"
; Its hooks taken out of Claude Code's and Codex's settings, so they never call a DynamicNotch that is gone.
Filename: "{app}\DynamicNotch.exe"; Parameters: "--unhook-all"; Flags: runhidden waituntilterminated; RunOnceId: "Unhook"

[UninstallDelete]
; Setups DynamicNotch downloaded to update itself: nothing of yours.
Type: filesandordirs; Name: "{localappdata}\DynamicNotch\updates"
Type: dirifempty; Name: "{localappdata}\DynamicNotch"
Type: dirifempty; Name: "{app}"

[Code]
const
  { The running DynamicNotch holds this from its start to its end (win/mod.rs), and its island is a window of this class. }
  DynamicNotchMutex = 'Local\DynamicNotch.gurmeetgupta22';
  DynamicNotchWindow = 'DynamicNotchIsland';
  WM_CLOSE = $0010;
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  ApprovedKey = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run';
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{{#Id}}_is1';

var
  { Whether a DynamicNotch was running when Setup closed it, and whether the install went through. }
  DynamicNotchWasRunning: Boolean;
  Installed: Boolean;

function GetWindowThreadProcessId(Wnd: HWND; var ProcessId: DWORD): DWORD;
  external 'GetWindowThreadProcessId@user32.dll stdcall';

{ Whether DynamicNotch isn't installed yet (not an update, nor a reinstall). }
function IsFirstInstall(): Boolean;
begin
  Result := not RegKeyExists(HKEY_CURRENT_USER, UninstallKey);
end;

{ Whether to start DynamicNotch after a quiet install: only if one was running. }
function StartsQuietly(): Boolean;
begin
  Result := WizardSilent and DynamicNotchWasRunning;
end;

{ The next number of a version ("1.10.0"), taken off its front; 0 when there is none. }
function NextNumber(var Rest: String): Integer;
var
  Dot: Integer;
begin
  Dot := Pos('.', Rest);
  if Dot = 0 then
  begin
    Result := StrToIntDef(Rest, 0);
    Rest := '';
  end
  else
  begin
    Result := StrToIntDef(Copy(Rest, 1, Dot - 1), 0);
    Rest := Copy(Rest, Dot + 1, Length(Rest));
  end;
end;

{ 1 when version A is newer than B, -1 when older, 0 when the same, number by number (a test version's
  "-beta.1" left out). }
function CompareVersions(A, B: String): Integer;
var
  I, X, Y: Integer;
begin
  if Pos('-', A) > 0 then
    A := Copy(A, 1, Pos('-', A) - 1);
  if Pos('-', B) > 0 then
    B := Copy(B, 1, Pos('-', B) - 1);
  Result := 0;
  for I := 1 to 4 do
  begin
    X := NextNumber(A);
    Y := NextNumber(B);
    if X <> Y then
    begin
      if X > Y then
        Result := 1
      else
        Result := -1;
      Exit;
    end;
  end;
end;

{ An older setup run by hand over a newer DynamicNotch asks first. Run quietly (winget asked for that version), it goes on. }
function InitializeSetup(): Boolean;
var
  Current: String;
begin
  Result := True;
  if not WizardSilent and RegQueryStringValue(HKEY_CURRENT_USER, UninstallKey, 'DisplayVersion', Current) and
    (CompareVersions(Current, '{#Version}') > 0) then
    Result := SuppressibleMsgBox('DynamicNotch ' + Current + ' is installed, which is newer than this setup''s ' +
      '{#Version}. Put DynamicNotch {#Version} in its place?', mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES;
end;

{ Whether a DynamicNotch runs in this session: it holds its mutex from its start to its end. }
function DynamicNotchRuns(): Boolean;
begin
  Result := CheckForMutexes(DynamicNotchMutex);
end;

{ Waits up to Millis for DynamicNotch to be gone; whether it is. }
function DynamicNotchGone(Millis: Integer): Boolean;
var
  Waited: Integer;
begin
  Waited := 0;
  while DynamicNotchRuns() and (Waited < Millis) do
  begin
    Sleep(100);
    Waited := Waited + 100;
  end;
  Result := not DynamicNotchRuns();
end;

{ Closes a running DynamicNotch, from wherever it runs: as its own Quit does (its window closed, so it puts everything away
  and takes its icon out of the notification area), and ended as Task Manager ends it only if it doesn't answer in
  ten seconds. Whether it is gone. }
function CloseDynamicNotch(): Boolean;
var
  Wnd: HWND;
  Pid: DWORD;
  Code: Integer;
begin
  Result := True;
  if not DynamicNotchRuns() then
    Exit;
  Wnd := FindWindowByClassName(DynamicNotchWindow);
  if Wnd <> 0 then
  begin
    Log('Closing the running DynamicNotch.');
    PostMessage(Wnd, WM_CLOSE, 0, 0);
    if DynamicNotchGone(10000) then
      Exit;
    Wnd := FindWindowByClassName(DynamicNotchWindow);
    Pid := 0;
    if (Wnd <> 0) and (GetWindowThreadProcessId(Wnd, Pid) <> 0) and (Pid <> 0) then
    begin
      Log('DynamicNotch did not close: ending it.');
      Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /PID ' + IntToStr(Pid), '', SW_HIDE, ewWaitUntilTerminated, Code);
    end;
  end;
  { Starting (its window not made yet) or ending: a moment more. }
  Result := DynamicNotchGone(5000);
end;

{ Called once you click Install, before Windows is asked which programs hold DynamicNotch's files. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  DynamicNotchWasRunning := DynamicNotchRuns();
  if not CloseDynamicNotch() then
    Result := 'DynamicNotch is still running. Quit it from its icon in the notification area (Quit DynamicNotch), then run ' +
      'Setup again.';
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    Installed := True;
end;

{ An install that didn't go through after DynamicNotch was closed for it: the DynamicNotch in place started again, as it was. }
procedure DeinitializeSetup();
var
  Code: Integer;
begin
  // Nested: the app's folder is known only once Setup got as far as closing DynamicNotch.
  if DynamicNotchWasRunning and not Installed then
    if FileExists(ExpandConstant('{app}\DynamicNotch.exe')) then
      ExecAsOriginalUser(ExpandConstant('{app}\DynamicNotch.exe'), '', '', SW_SHOWNORMAL, ewNoWait, Code);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Code: Integer;
  Command: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    { DynamicNotch closed before its files go; one that can't be closed is ended, as the uninstall can't wait for it. }
    if not CloseDynamicNotch() then
      Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM DynamicNotch.exe', '', SW_HIDE, ewWaitUntilTerminated, Code);
  end
  else if CurUninstallStep = usPostUninstall then
  begin
    { DynamicNotch's own Run entry (its "Start with Windows"), when it starts this DynamicNotch, and Task Manager's record of it. }
    if RegQueryStringValue(HKEY_CURRENT_USER, RunKey, 'DynamicNotch', Command) and
      (Pos(Lowercase(ExpandConstant('{app}\DynamicNotch.exe')), Lowercase(Command)) > 0) then
      RegDeleteValue(HKEY_CURRENT_USER, RunKey, 'DynamicNotch');
    if not RegValueExists(HKEY_CURRENT_USER, RunKey, 'DynamicNotch') then
      RegDeleteValue(HKEY_CURRENT_USER, ApprovedKey, 'DynamicNotch');
    { Kept unless you say otherwise (and always when uninstalled quietly): installed again, DynamicNotch is as it was. }
    if SuppressibleMsgBox('Remove your DynamicNotch settings, reminders and events, and what DynamicNotch keeps on this computer ' +
      '(clipboard history, lyrics, speech models) too?' + #13#10#13#10 + 'Choose No to find them as they were ' +
      'if you install DynamicNotch again.', mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES then
    begin
      DelTree(ExpandConstant('{userappdata}\DynamicNotch'), True, True, True);
      DelTree(ExpandConstant('{localappdata}\DynamicNotch'), True, True, True);
    end;
  end;
end;
