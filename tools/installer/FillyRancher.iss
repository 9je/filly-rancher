; Filly Rancher web installer (Inno Setup 7). The setup itself is a few MB: it
; downloads the game archive from tf2sex.com, checks its SHA-256, unpacks it and
; makes the shortcuts. Build: tools/installer/build.sh <version> (compiles in winvm).
; WHY (owner, 2026-12-20): "a lighter download installer file ... a mlp themed
; installer would rock so hard". The 2.6 GB game stays on tf2sex.com.

#ifndef AppVer
  #define AppVer "0.1.2"
#endif
#ifndef PackSha
  #define PackSha "SET_BY_BUILD"
#endif
#ifndef PackSize
  #define PackSize "650000000"
#endif
#define PackUrl "https://tf2sex.com/fillyrancher/FillyRancher-v" + AppVer + ".7z"

[Setup]
AppId={{8C1F6B2E-5A4D-4F7B-9E3A-F1A7C0DE2012}
AppName=Filly Rancher
AppVersion={#AppVer}
AppVerName=Filly Rancher v{#AppVer}
AppPublisher=Filly Rancher
DefaultDirName={autopf}\Filly Rancher
DefaultGroupName=Filly Rancher
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
WizardStyle=modern
WizardSizePercent=110
WizardImageFile=wizard_100.bmp,wizard_150.bmp,wizard_200.bmp
WizardSmallImageFile=small_100.bmp,small_150.bmp,small_200.bmp
SetupIconFile=filly.ico
UninstallDisplayIcon={app}\FillyRancher.exe
UninstallDisplayName=Filly Rancher
OutputDir=out
OutputBaseFilename=FillyRancher-Setup-v{#AppVer}
Compression=lzma2/max
SolidCompression=yes
ExtraDiskSpaceRequired=3400000000
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Messages]
WelcomeLabel1=Welcome to Filly Rancher!
WelcomeLabel2=This little installer fetches the ranch (about [size] MB) from tf2sex.com and sets it up for you.%n%nPonyville is expecting you. Grab a snack while the ponies pack.
SelectDirDesc=Where should the ranch be built?
SelectDirLabel3=The ranch will be set up in this folder.
ReadyLabel1=Saddled up and ready to ride.
ReadyLabel2a=Click Install to download the ranch and settle in.
InstallingLabel=Unpacking hay bales, fences and ponies...
FinishedHeadingLabel=The ponies are waiting!
FinishedLabel=Filly Rancher is ready to play. Fluttershy saved you a spot by the pens.
ClickFinish=Click Finish, and mind the bunnies.
ExitSetupMessage=Leave now? The ponies will be so disappointed.%n%nYou can run this installer again any time.

[Tasks]
Name: desktopicon; Description: "Put a pony on my desktop (shortcut)"; GroupDescription: "Extras:"

[Files]
Source: "jingle.wav"; Flags: dontcopy
Source: "{tmp}\FillyRancher.7z"; DestDir: "{app}"; ExternalSize: {#PackSize}; \
  Flags: external extractarchive recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{group}\Filly Rancher"; Filename: "{app}\FillyRancher.exe"
Name: "{group}\Uninstall Filly Rancher"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Filly Rancher"; Filename: "{app}\FillyRancher.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\FillyRancher.exe"; Description: "Gallop into Filly Rancher now"; \
  Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
function PlayJingle(Name: String; Flags: Cardinal): Integer;
  external 'sndPlaySoundW@winmm.dll stdcall';
function StopJingle(Name: Integer; Flags: Cardinal): Integer;
  external 'sndPlaySoundW@winmm.dll stdcall';

const
  SND_ASYNC = $0001;
  SND_NODEFAULT = $0002;

var
  DownloadPage: TDownloadWizardPage;
  MusicButton: TNewButton;
  MusicOn: Boolean;

procedure StartMusic;
begin
  PlayJingle(ExpandConstant('{tmp}\jingle.wav'), SND_ASYNC or SND_NODEFAULT);
end;

procedure MusicClick(Sender: TObject);
begin
  MusicOn := not MusicOn;
  if MusicOn then begin
    StartMusic;
    MusicButton.Caption := 'Music: on';
  end else begin
    StopJingle(0, 0);
    MusicButton.Caption := 'Music: off';
  end;
end;

procedure InitializeWizard;
var
  Welcome: String;
begin
  Welcome := WizardForm.WelcomeLabel2.Caption;
  StringChangeEx(Welcome, '[size]', IntToStr({#PackSize} div 1000000), True);
  WizardForm.WelcomeLabel2.Caption := Welcome;
  DownloadPage := CreateDownloadPage('Rounding up the ponies...',
    'Downloading the ranch from tf2sex.com. Every byte is checked on arrival.', nil);
  DownloadPage.ShowBaseNameInsteadOfUrl := True;

  MusicButton := TNewButton.Create(WizardForm);
  MusicButton.Parent := WizardForm;
  MusicButton.Left := ScaleX(12);
  MusicButton.Top := WizardForm.CancelButton.Top;
  MusicButton.Width := ScaleX(90);
  MusicButton.Height := WizardForm.CancelButton.Height;
  MusicButton.OnClick := @MusicClick;
  ExtractTemporaryFile('jingle.wav');
  MusicOn := not WizardSilent;
  if MusicOn then begin
    StartMusic;
    MusicButton.Caption := 'Music: on';
  end else
    MusicButton.Caption := 'Music: off';
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Error: String;
begin
  Result := True;
  if CurPageID = wpReady then begin
    DownloadPage.Clear;
    DownloadPage.Add('{#PackUrl}', 'FillyRancher.7z', '{#PackSha}');
    DownloadPage.Show;
    try
      try
        DownloadPage.Download;
      except
        if DownloadPage.AbortedByUser then
          Log('Download cancelled by the player.')
        else begin
          Error := 'The ranch could not be downloaded (' + GetExceptionMessage + ').' + #13#10#13#10 + 'Check your connection and try again.';
          SuppressibleMsgBox(Error, mbCriticalError, MB_OK, IDOK);
        end;
        Result := False;
      end;
    finally
      DownloadPage.Hide;
    end;
  end;
end;

procedure DeinitializeSetup;
begin
  StopJingle(0, 0);
end;
