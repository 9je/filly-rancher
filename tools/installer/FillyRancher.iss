; Filly Rancher web installer (Inno Setup 7). The setup itself is a few MB: it
; downloads the game archive from tf2sex.com, checks its SHA-256, unpacks it and
; makes the shortcuts. Build: tools/installer/build.sh <version> (compiles in winvm).
; WHY (owner, 2026-12-20): "a lighter download installer file ... a mlp themed
; installer would rock so hard". The 3.7 GB game stays on tf2sex.com.

#ifndef AppVer
  #define AppVer "0.1.2"
#endif
#ifndef PackSha
  #define PackSha "SET_BY_BUILD"
#endif
#ifndef PackSize
  #define PackSize "650000000"
#endif
#ifndef PackUrl
  #define PackUrl "https://tf2sex.com/fillyrancher/FillyRancher-v" + AppVer + ".7z"
#endif

[Setup]
AppId={{8C1F6B2E-5A4D-4F7B-9E3A-F1A7C0DE2012}
AppName=Filly Rancher
AppVersion={#AppVer}
AppVerName=Filly Rancher v{#AppVer}
AppPublisher=Filly Rancher
DefaultDirName={autopf}\Filly Rancher
DefaultGroupName=Filly Rancher
DisableProgramGroupPage=yes
; (Inno leaves the welcome page out unless told: the herd on it was never seen before 2026-12-27.)
DisableWelcomePage=no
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
ExtraDiskSpaceRequired=5000000000
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Messages]
WelcomeLabel1=Welcome to Filly Rancher!
WelcomeLabel2=This little installer fetches the ranch (about [size] MB) and sets it up for you.%n%nThe whole herd came to say hi!
SelectDirDesc=Where should the ranch be built?
SelectDirLabel3=The ranch will be set up in this folder.
ReadyLabel1=Saddled up and ready to ride.
ReadyLabel2a=Click Install to download the ranch and settle in.
InstallingLabel=Unpacking hay bales, fences and Pinkies...
FinishedHeadingLabel=The ponies are waiting!
FinishedLabel=Filly Rancher is ready to play. Trixie says you may applaud.
ClickFinish=Click Finish, and mind the bunnies.
ExitSetupMessage=Leave now? The ponies will be so disappointed.%n%nYou can run this installer again any time.

[Tasks]
Name: desktopicon; Description: "Put a pony on my desktop (shortcut)"; GroupDescription: "Extras:"

[Files]
; The page pictures (tools/installer/make_art.py), one per display scale.
Source: "herd_100.bmp"; Flags: dontcopy
Source: "herd_150.bmp"; Flags: dontcopy
Source: "herd_200.bmp"; Flags: dontcopy
Source: "photo_100.bmp"; Flags: dontcopy
Source: "photo_150.bmp"; Flags: dontcopy
Source: "photo_200.bmp"; Flags: dontcopy
Source: "maud_*.bmp"; Flags: dontcopy
Source: "rainbow_*.bmp"; Flags: dontcopy
Source: "pinkie_*.bmp"; Flags: dontcopy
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
// No sound (owner 2026-12-21: "no sound"), nothing that moves, and small (owner 2026-12-27). More ponies instead: the friends on the welcome
// page and a group photo on the finish page, under the text.
var
  DownloadPage: TDownloadWizardPage;
  HerdImage, PhotoImage: TBitmapImage;

// The picture made for this display's scale: 100, 150 or 200 percent.
function ScaleSuffix: String;
begin
  if ScaleX(100) >= 175 then
    Result := '200'
  else if ScaleX(100) >= 125 then
    Result := '150'
  else
    Result := '100';
end;

function AddPicture(Page: TNewNotebookPage; Name: String): TBitmapImage;
var
  FileName: String;
begin
  FileName := Name + '_' + ScaleSuffix + '.bmp';
  ExtractTemporaryFile(FileName);
  Result := TBitmapImage.Create(WizardForm);
  Result.Parent := Page;
  Result.Stretch := True;
  Result.Bitmap.LoadFromFile(ExpandConstant('{tmp}\') + FileName);
end;

// At its own size, centered in [Left, Left + Width), its bottom on Bottom; shrunk (keeping its
// shape) if it would be wider than Width or reach above MinTop.
procedure PlacePicture(Img: TBitmapImage; Left, Width, MinTop, Bottom: Integer);
var
  W, H: Integer;
begin
  W := Img.Bitmap.Width;
  H := Img.Bitmap.Height;
  if W > Width then begin
    H := H * Width div W;
    W := Width;
  end;
  if (Bottom - H < MinTop) and (Bottom - MinTop > 0) then begin
    W := W * (Bottom - MinTop) div H;
    H := Bottom - MinTop;
  end;
  Img.Left := Left + (Width - W) div 2;
  Img.Top := Bottom - H;
  Img.Width := W;
  Img.Height := H;
  Img.Visible := H >= ScaleY(40);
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

  HerdImage := AddPicture(WizardForm.WelcomePage, 'herd');
  PhotoImage := AddPicture(WizardForm.FinishedPage, 'photo');
end;

// Somepony else in the corner.
procedure CornerPony(Name: String);
var
  FileName: String;
begin
  FileName := Name + '_' + ScaleSuffix + '.bmp';
  ExtractTemporaryFile(FileName);
  WizardForm.WizardSmallBitmapImage.Bitmap.LoadFromFile(ExpandConstant('{tmp}\') + FileName);
end;

procedure CurPageChanged(CurPageID: Integer);
var
  Below: Integer;
begin
  if CurPageID = wpSelectTasks then
    CornerPony('maud')
  else if CurPageID = wpReady then
    CornerPony('rainbow')
  else if CurPageID = wpInstalling then
    CornerPony('pinkie');
  if CurPageID = wpWelcome then begin
    // The welcome text is three short lines; the herd stands under it.
    PlacePicture(HerdImage, WizardForm.WelcomeLabel2.Left, WizardForm.WelcomeLabel2.Width,
      WizardForm.WelcomeLabel2.Top + ScaleY(76), WizardForm.WelcomePage.Height - ScaleY(16));
    if HerdImage.Visible then
      WizardForm.WelcomeLabel2.Height := HerdImage.Top - WizardForm.WelcomeLabel2.Top - ScaleY(4);
  end else if CurPageID = wpFinished then begin
    Below := WizardForm.FinishedLabel.Top + WizardForm.FinishedLabel.Height;
    if WizardForm.RunList.Visible then begin
      // (One line in it, but it takes the whole page: the photo had no room and was never shown before 2026-12-27.)
      WizardForm.RunList.Height := ScaleY(26);
      Below := WizardForm.RunList.Top + WizardForm.RunList.Height;
    end;
    PlacePicture(PhotoImage, WizardForm.FinishedLabel.Left, WizardForm.FinishedLabel.Width,
      Below + ScaleY(8), WizardForm.FinishedPage.Height - ScaleY(16));
  end;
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
          Error := 'Derpy: "I just don''t know what went wrong!"' + #13#10#13#10 + 'The ranch could not be downloaded (' + GetExceptionMessage + ').' + #13#10#13#10 + 'Check your connection and try again.';
          SuppressibleMsgBox(Error, mbCriticalError, MB_OK, IDOK);
        end;
        Result := False;
      end;
    finally
      DownloadPage.Hide;
    end;
  end;
end;
