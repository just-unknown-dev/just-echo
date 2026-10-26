# Builds the release app bundle and copies it into play-store/release/
# (gitignored), named after the version in pubspec.yaml.
#
#   powershell -ExecutionPolicy Bypass -File play-store\build-aab.ps1

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$signed = Test-Path 'android/key.properties'
if (-not $signed) {
    Write-Warning ('android/key.properties is missing, so the bundle will be signed with the DEBUG key and ' +
        'Play will reject it. See "Create your upload key" in play-store/README.md.')
}

# e.g. "1.0.0+1" -> "1.0.0-build1"
$version = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value
$tag = $version.Replace('+', '-build')

flutter build appbundle --release
if ($LASTEXITCODE -ne 0) { throw "flutter build appbundle failed (exit $LASTEXITCODE)" }

$out = Join-Path $root 'play-store/release'
New-Item -ItemType Directory -Force $out | Out-Null
$name = if ($signed) { "just-echo-$tag.aab" } else { "just-echo-$tag-DEBUG-SIGNED.aab" }
Copy-Item 'build/app/outputs/bundle/release/app-release.aab' (Join-Path $out $name) -Force
Write-Host "Bundle ready: play-store/release/$name"
