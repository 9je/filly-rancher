# Runs inside winvm: install Inno Setup, compile the web installer, then install the
# game with it silently (real download from tf2sex.com) and check the unpacked exe.
param([string]$Ver='0.1.2', [string]$Sha='96cdefd50c27b613e2bc552080e66876e7bc73553c1ec303d06f6e9f477d7b01', [string]$Size='461829888', [string]$ExeSha='9410a1b905d236e58bca5796f838e169622bbc2ef1bb59aca7d8ea7b45f6d9e0')
$ErrorActionPreference = "Stop"
$w = "C:\winvm"
Start-Process "$w\innosetup.exe" -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/CURRENTUSER','/DIR=C:\Inno' -Wait
$ErrorActionPreference = "Continue"
cmd /c "C:\Inno\ISCC.exe /DAppVer=$Ver /DPackSha=$Sha /DPackSize=$Size $w\src\FillyRancher.iss > $w\iscc.log 2>&1"
$rc = $LASTEXITCODE
$ErrorActionPreference = "Stop"
if ($rc -ne 0) { Get-Content "$w\iscc.log" | Select-Object -Last 8; exit 3 }
$setup = Get-ChildItem "$w\src\out\*.exe" | Select-Object -First 1
Copy-Item $setup.FullName "$w\setup.exe"
"SETUP_SIZE $($setup.Length)"
$t = Get-Date
$p = Start-Process "$w\setup.exe" -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/DIR=C:\FR',"/LOG=$w\setup.log",'/TASKS=desktopicon' -Wait -PassThru
"SETUP_EXIT $($p.ExitCode) in $([int]((Get-Date)-$t).TotalSeconds) s"
Get-ChildItem C:\FR | Format-Table Name, Length -AutoSize | Out-String
$h = (Get-FileHash C:\FR\FillyRancher.exe -Algorithm SHA256).Hash.ToLower()
if ($h -eq $ExeSha) { "EXE_SHA_OK" } else { "EXE_SHA_BAD $h"; exit 4 }
if (Test-Path "$env:USERPROFILE\Desktop\Filly Rancher.lnk") { "SHORTCUT_OK" } else { "SHORTCUT_MISSING"; exit 5 }
if (Test-Path "C:\FR\unins000.exe") { "UNINSTALLER_OK" } else { "UNINSTALLER_MISSING"; exit 6 }
"ALL_OK"
