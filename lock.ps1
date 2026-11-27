# Locks the whole game with your password and uploads only the locked file.
# Run:  powershell -ExecutionPolicy Bypass -File lock.ps1
$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$project = Split-Path $repo
$openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$tar = "$env:SystemRoot\System32\tar.exe"
$id = [guid]::NewGuid()
$pack = Join-Path $env:TEMP "game-$id.tar.gz"
$locked = Join-Path $env:TEMP "game-$id.locked"

try {
    Write-Host 'Packing the game...'
    # Left out: the big sound library (the game has its own copies in LudoRivals) and pack demos.
    $skip = @(
        'Assets/Ultimate Casual Game SFX and Music Pack*',
        'Assets/Feel/FeelDemos*',
        'Assets/Feel/MMFeedbacks*',
        'Assets/Feel/MMTools*',
        'Assets/Feel/Skills*',
        'Assets/Feel/NiceVibrations/Demo*',
        'Assets/Feel/NiceVibrations/HapticSamples*',
        'Assets/JMO Assets/Cartoon FX Remaster/Demo Assets*',
        'Assets/JMO Assets/Cartoon FX Remaster/CFXRF Demo.unity*',
        'Assets/JMO Assets/*.unitypackage*',
        'Assets/Lana Studio/Hyper Casual FX/Demo*'
    ) | ForEach-Object { "--exclude=$_" }
    & $tar @skip -czf $pack -C $project Assets Packages ProjectSettings Docs
    if ($LASTEXITCODE -ne 0) { throw 'Packing failed.' }

    Write-Host ''
    Write-Host 'Type your password two times. Nothing shows while you type.'
    Write-Host 'Use 16 letters or more. If you forget it, nobody can open the locked file.'
    & $openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -salt -in $pack -out $locked
    if ($LASTEXITCODE -ne 0) { throw 'Not locked. The two passwords may be different. Run again.' }

    Move-Item -Force $locked (Join-Path $repo 'game.locked')
}
finally {
    Remove-Item -Force -ErrorAction SilentlyContinue $pack, $locked
}

$size = (Get-Item (Join-Path $repo 'game.locked')).Length / 1MB
if ($size -ge 95) { throw "game.locked is $([int]$size) MB. GitHub refuses files of 100 MB. Not uploaded." }
Write-Host ("Locked: game.locked ({0:N1} MB). Uploading..." -f $size)

# .gitignore lets only the allowed files in, so no plain game file can be uploaded.
git -C $repo add -A
git -C $repo commit -m 'Update locked game'
if ($LASTEXITCODE -ne 0) { throw 'Saving the change failed.' }
git -C $repo push
if ($LASTEXITCODE -ne 0) { throw 'Upload failed.' }
Write-Host 'Done.'
