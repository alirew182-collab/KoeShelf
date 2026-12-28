# Все проверки разом, с кратким выводом. Полный лог: build/check.log
$ErrorActionPreference = 'Continue'
$log = 'build/check.log'; New-Item -ItemType Directory -Force build | Out-Null
dart format --output=none --set-exit-if-changed lib test | Select-Object -Last 1; $f = $LASTEXITCODE
flutter analyze --no-pub *> $log; $a = $LASTEXITCODE
flutter test --no-pub *>> $log; $t = $LASTEXITCODE
Get-Content $log | Select-String -Pattern 'error|warning|info -|EXCEPTION|\[E\]|passed|failed|No issues' | Select-Object -Last 40
Write-Output "format: $f  analyze: $a  test: $t"
exit ($f + $a + $t)
