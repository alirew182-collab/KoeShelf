# Собирает APK для телефонов и складывает их в dist/<версия>/. Ключ YouTube берётся из keys.json, если он есть.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$keys = @(if (Test-Path keys.json) { '--dart-define-from-file=keys.json' })
flutter build apk --release --split-per-abi --target-platform 'android-arm,android-arm64' @keys
if ($LASTEXITCODE) { exit $LASTEXITCODE }
$version = ((Get-Content pubspec.yaml | Select-String '^version:\s*([\d.]+)').Matches[0].Groups[1].Value)
$own = Test-Path android\key.properties
if (-not $own) { Write-Warning 'Нет android\key.properties: APK подписан отладочным ключом. Для себя годится, для публикации нет.' }
$mark = if ($own) { '' } else { '-debugkey' }
New-Item -ItemType Directory -Force "dist\$version" | Out-Null
foreach ($p in @(@('arm64-v8a', 'arm64'), @('armeabi-v7a', 'armv7'))) {
  $to = "dist\$version\KoeShelf-$version-android-$($p[1])$mark.apk"
  Copy-Item "build\app\outputs\flutter-apk\app-$($p[0])-release.apk" $to -Force
  Write-Output $to
}
