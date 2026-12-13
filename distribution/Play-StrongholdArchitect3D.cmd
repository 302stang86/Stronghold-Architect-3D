@echo off
setlocal
title Stronghold Architect 3D
powershell.exe -NoLogo -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$ProgressPreference = 'SilentlyContinue';" ^
  "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12;" ^
  "$target = Join-Path $env:USERPROFILE 'Downloads\Phase 20\StrongholdArchitect3D.exe';" ^
  "if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { Write-Host ('Could not find ' + $target); exit 2 };" ^
  "if (Get-Process -Name 'StrongholdArchitect3D' -ErrorAction SilentlyContinue) { Write-Host 'Close Stronghold Architect 3D before checking for updates.'; exit 3 };" ^
  "$temporary = $target + '.' + [guid]::NewGuid().ToString('N') + '.download';" ^
  "$checksum_file = $temporary + '.sha256';" ^
  "try {" ^
  "  Write-Host 'Checking for a verified Windows build...';" ^
  "  $repo = '302stang86/Stronghold-Architect-3D';" ^
  "  $latest = Invoke-RestMethod -Uri ('https://api.github.com/repos/' + $repo + '/releases/latest') -UserAgent 'StrongholdArchitect3D-WindowsUpdater' -TimeoutSec 15;" ^
  "  if ($latest.tag_name -notmatch '\AWindows-[0-9a-f]{12}\z') { throw 'The latest release is not on the Windows update channel.' };" ^
  "  $base = 'https://github.com/' + $repo + '/releases/download/' + $latest.tag_name + '/';" ^
  "  Invoke-WebRequest -Uri ($base + 'StrongholdArchitect3D.sha256') -UseBasicParsing -OutFile $checksum_file -TimeoutSec 15;" ^
  "  $expected = (Get-Content -LiteralPath $checksum_file -Raw).Trim();" ^
  "  if ($expected -notmatch '\A[0-9a-fA-F]{64}\z') { throw 'The release checksum is invalid.' };" ^
  "  if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -eq $expected) { Write-Host 'Your game is up to date.' } else {" ^
  "    Write-Host 'Downloading the new Windows executable...';" ^
  "    Invoke-WebRequest -Uri ($base + 'StrongholdArchitect3D.exe') -UseBasicParsing -OutFile $temporary -TimeoutSec 120;" ^
  "    if ((Get-FileHash -LiteralPath $temporary -Algorithm SHA256).Hash -ne $expected) { throw 'The download did not match its checksum.' };" ^
  "    [IO.File]::Replace($temporary, $target, ($target + '.previous'), $false);" ^
  "    Write-Host ('Updated ' + $target);" ^
  "  };" ^
  "} catch {" ^
  "  Write-Warning ('Could not update. Launching the existing game. ' + $_.Exception.Message);" ^
  "} finally {" ^
  "  Remove-Item -LiteralPath $temporary,$checksum_file -ErrorAction SilentlyContinue;" ^
  "};" ^
  "try { Start-Process -FilePath $target -WorkingDirectory (Split-Path -LiteralPath $target) } catch { Write-Host $_.Exception.Message; exit 4 };"
if errorlevel 1 pause
endlocal
