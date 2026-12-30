# Собирает Windows-версию и складывает переносимый архив в dist/<версия>/.
# -Public: сборка для всех, без keys.json, в dist/public/<версия>/.
param([switch]$Public)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
# Без этих программ «Доступ» не работает.
foreach ($x in 'tor', 'lyrebird', 'ciadpi', 'koewg') { if (-not (Test-Path "windows\access\$x.exe")) { throw "Нет windows\access\$x.exe: запустите bash scripts/access/build.sh" } }
$dist = if ($Public) { 'dist\public' } else { 'dist' }
$keys = @(if (-not $Public -and (Test-Path keys.json)) { '--dart-define-from-file=keys.json' })
flutter build windows --release @keys
if ($LASTEXITCODE) { exit $LASTEXITCODE }
$rel = 'build\windows\x64\runner\Release'
if (-not (Test-Path "$rel\koeshelf.exe")) { throw "Нет $rel\koeshelf.exe" }

# Библиотеки Visual C++ кладём рядом, чтобы программа запускалась на чистом компьютере.
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$vs = & $vswhere -latest -products * -property installationPath
$crt = Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory | Sort-Object FullName | Select-Object -Last 1
if (-not $crt) { throw 'Не найдены библиотеки Visual C++ (VC\Redist)' }
Copy-Item "$($crt.FullName)\msvcp140*.dll", "$($crt.FullName)\vcruntime140*.dll" $rel
Copy-Item THIRD_PARTY_NOTICES.md $rel

$version = ((Get-Content pubspec.yaml | Select-String '^version:\s*([\d.]+)').Matches[0].Groups[1].Value)
New-Item -ItemType Directory -Force "$dist\$version" | Out-Null
$zip = "$dist\$version\KoeShelf-$version-windows-x64.zip"
Compress-Archive -Path "$rel\*" -DestinationPath $zip -Force
Write-Output $zip
