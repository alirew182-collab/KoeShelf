# Собирает APK для телефонов и складывает их в dist/<версия>/. Ключ YouTube берётся из keys.json, если он есть.
# -Public: сборка для всех, без keys.json, в dist/public/<версия>/.
param([switch]$Public)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
# Без этих программ «Доступ» не работает.
foreach ($abi in 'arm64-v8a', 'armeabi-v7a') { foreach ($x in 'libTor', 'liblyrebird', 'libbyedpi', 'libkoewg') { if (-not (Test-Path "android\app\src\main\jniLibs\$abi\$x.so")) { throw "Нет $x.so для ${abi}: запустите bash scripts/access/build.sh" } } }
$dist = if ($Public) { 'dist\public' } else { 'dist' }
$keys = @(if (-not $Public -and (Test-Path keys.json)) { '--dart-define-from-file=keys.json' })
flutter build apk --release --split-per-abi --target-platform 'android-arm,android-arm64' @keys
if ($LASTEXITCODE) { exit $LASTEXITCODE }
# Значки, которые ищут по имени: без них плеер роняет приложение, а уведомления молчат (так было в 1.2.0–1.2.5).
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { "$env:LOCALAPPDATA\Android\Sdk" }
$aapt = Get-ChildItem "$sdk\build-tools\*\aapt2.exe" | Select-Object -Last 1
if (-not $aapt) { throw 'Нет aapt2: нечем проверить значки в APK.' }
foreach ($abi in 'arm64-v8a', 'armeabi-v7a') {
  $res = (& $aapt.FullName dump resources "build\app\outputs\flutter-apk\app-$abi-release.apk") -join "`n"
  foreach ($n in 'ic_notification', 'audio_service_play_arrow', 'audio_service_pause', 'audio_service_stop') {
    if ($res -notmatch "drawable/$n\b") { throw "В APK ($abi) нет значка ${n}: проверьте res/raw/keep.xml." }
  }
}
$version = ((Get-Content pubspec.yaml | Select-String '^version:\s*([\d.]+)').Matches[0].Groups[1].Value)
$own = Test-Path android\key.properties
if (-not $own) { Write-Warning 'Нет android\key.properties: APK подписан отладочным ключом. Для себя годится, для публикации нет.' }
$mark = if ($own) { '' } else { '-debugkey' }
New-Item -ItemType Directory -Force "$dist\$version" | Out-Null
foreach ($p in @(@('arm64-v8a', 'arm64'), @('armeabi-v7a', 'armv7'))) {
  $to = "$dist\$version\KoeShelf-$version-android-$($p[1])$mark.apk"
  Copy-Item "build\app\outputs\flutter-apk\app-$($p[0])-release.apk" $to -Force
  Write-Output $to
}
