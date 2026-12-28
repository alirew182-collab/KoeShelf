# Создаёт junction-ссылки на Windows-плагины Flutter.
# Нужен только если в Windows выключен режим разработчика: junction не требует прав администратора.
$root = Split-Path $PSScriptRoot -Parent
$deps = Join-Path $root '.flutter-plugins-dependencies'
if (-not (Test-Path $deps)) { Write-Output 'Сначала выполните flutter pub get'; exit 1 }
$dir = Join-Path $root 'windows\flutter\ephemeral\.plugin_symlinks'
New-Item -ItemType Directory -Force $dir | Out-Null
$n = 0
foreach ($p in (Get-Content $deps -Raw -Encoding UTF8 | ConvertFrom-Json).plugins.windows) {
  $link = Join-Path $dir $p.name
  $target = $p.path.TrimEnd('\')
  if (Test-Path $link) {
    if ((Get-Item $link).Target -eq $target) { continue }
    cmd /c rmdir "$link"
  }
  New-Item -ItemType Junction -Path $link -Target $target | Out-Null
  $n++
}
Write-Output "links created: $n"
