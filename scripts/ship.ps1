param (
    [ValidateSet("stable", "preview")]
    [string]$Channel = "stable",
    [Parameter(Mandatory = $true)]
    [string]$DropboxUrl,
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

if ($DropboxUrl -notmatch '^https://(www\.)?dropbox\.com/') {
    throw "Informe um link HTTPS compartilhado do Dropbox."
}

$arguments = @(
    "scripts/prepare_release.py",
    "--channel", $Channel,
    "--update-url", $DropboxUrl
)

if ($SkipBuild) {
    $arguments += "--skip-build"
}

python @arguments
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

Write-Host "Release preparado. O envio do APK ao Dropbox e a atualizacao do Supabase sao manuais."
