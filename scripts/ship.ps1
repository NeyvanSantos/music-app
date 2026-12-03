param (
    [ValidateSet("stable", "preview")]
    [string]$Channel = "stable",
    [Parameter(Mandatory = $true)]
    [string]$DropboxUrl,
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

throw "Este script foi desativado: releases do Somax nao podem usar Surge. Gere o APK e aguarde o link do Dropbox antes de atualizar o Supabase."

function Get-FlutterCommand {
    $localPropertiesPath = "android/local.properties"
    if (Test-Path $localPropertiesPath) {
        $flutterSdkLine = Get-Content $localPropertiesPath | Where-Object { $_ -like "flutter.sdk=*" } | Select-Object -First 1
        if ($flutterSdkLine) {
            $flutterSdk = ($flutterSdkLine -split "=", 2)[1].Replace("\\", "\")
            $flutterBat = Join-Path $flutterSdk "bin\flutter.bat"
            if (Test-Path $flutterBat) {
                return $flutterBat
            }
        }
    }

    return "flutter"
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
