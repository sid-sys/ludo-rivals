# Opens game.locked with your password into a new folder called Unlocked.
# Run:  powershell -ExecutionPolicy Bypass -File unlock.ps1
$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$tar = "$env:SystemRoot\System32\tar.exe"
$out = Join-Path $repo 'Unlocked'
if (Test-Path $out) { throw "The folder $out already exists. Move or delete it first." }
$pack = Join-Path $env:TEMP "game-$([guid]::NewGuid()).tar.gz"

try {
    & $openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -in (Join-Path $repo 'game.locked') -out $pack
    if ($LASTEXITCODE -ne 0) { throw 'Wrong password.' }
    New-Item -ItemType Directory $out | Out-Null
    & $tar -xzf $pack -C $out
    if ($LASTEXITCODE -ne 0) { throw 'Unpacking failed.' }
    Write-Host "Done. The game is in $out"
}
finally {
    Remove-Item -Force -ErrorAction SilentlyContinue $pack
}
