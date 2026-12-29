#!/usr/bin/env bash
# Программы для вкладки «Доступ»: скачивает официальные выпуски, сверяет SHA-256 и раскладывает по сборкам.
# В Git их нет. Запускать один раз и после смены версий: bash scripts/access/build.sh [папка для работы]
# Нужны Android NDK и интернет. Go скачивается в рабочую папку, систему не меняет.
set -euo pipefail
cd "$(dirname "$0")/../.."; R=$PWD
W=${1:-$HOME/develop/access}; mkdir -p "$W/dl"; W=$(cd "$W" && pwd)
TOR=16.0.4 BYE=0.17.3 WG=1.1.3 GO=1.27.5
get() { # адрес файл сумма
  [ -f "$W/dl/$2" ] && echo "$3 *$W/dl/$2" | sha256sum -c --quiet 2>/dev/null && return
  rm -f "$W/dl/$2"; curl -sSfL -o "$W/dl/$2" "$1"
  echo "$3 *$W/dl/$2" | sha256sum -c --quiet || { echo "Сумма не сошлась: $2"; exit 1; }
}
while read -r sum url; do case $sum in ''|\#*) ;; *) get "$url" "$(basename "$url")" "$sum" & esac; done < scripts/access/sums.txt
wait
J=android/app/src/main/jniLibs; X=windows/access; mkdir -p $X
N=$(ls -d "${ANDROID_HOME:-$HOME/AppData/Local/Android/Sdk}"/ndk/* | tail -1)/toolchains/llvm/prebuilt/windows-x86_64/bin
rm -rf "$W/work"; mkdir -p "$W/work"/{tw,wg,bye,bw}; cd "$W/work"
tar xzf ../dl/tor-expert-bundle-windows-x86_64-$TOR.tar.gz -C tw
tar xzf ../dl/v$WG.tar.gz -C wg --strip 1; tar xzf ../dl/v$BYE.tar.gz -C bye --strip 1; unzip -qo ../dl/byedpi-17.3-x86_64-w64.zip -d bw
[ -x ../go/bin/go.exe ] || unzip -qo ../dl/go$GO.windows-amd64.zip -d ..
cp tw/tor/tor.exe tw/tor/pluggable_transports/lyrebird.exe bw/ciadpi.exe "$R/$X/"
python - "$R" <<'P'
import json, sys
j = json.load(open('tw/tor/pluggable_transports/pt_config.json'))['bridges']
json.dump({k: j[k] for k in ('obfs4', 'snowflake', 'meek')}, open(sys.argv[1] + '/assets/access/bridges.json', 'w', newline='\n'), indent=1)
P
# WireGuard: своя маленькая программа поверх wireproxy. Настройки читает из stdin.
cd wg
sed -i 's/^func ParseConfig(path string)/func ParseConfig(path any)/; s/filepath.Dir(path)/"."/' config.go
mkdir -p cmd/koewg; cp "$R/native/koewg/main.go" cmd/koewg/
export GOROOT=$(cygpath -m "$W/go") GOPATH=$(cygpath -m "$W/gopath") GOCACHE=$(cygpath -m "$W/gocache") GOTOOLCHAIN=local GOTELEMETRY=off
wg() { "$W/go/bin/go.exe" build -trimpath -ldflags '-s -w' -o "$1" ./cmd/koewg; }
CGO_ENABLED=0 wg "$(cygpath -m "$R/$X/koewg.exe")"
cd ..
for p in 'arm64-v8a aarch64 aarch64-linux-android26 arm64' 'armeabi-v7a armv7 armv7a-linux-androideabi26 arm' 'x86_64 x86_64 x86_64-linux-android26 amd64'; do
  set -- $p; O="$R/$J/$1"; mkdir -p "$O" "t$1"
  tar xzf ../dl/tor-expert-bundle-android-$2-$TOR.tar.gz -C "t$1"
  # Android запускает только файлы lib*.so из папки библиотек.
  cp "t$1/tor/libTor.so" "$O/libTor.so"; cp "t$1/tor/pluggable_transports/lyrebird" "$O/liblyrebird.so"
  (cd bye; "$N/clang.exe" --target=$3 -D_DEFAULT_SOURCE -I. -std=c99 -O2 -w -s -fPIE -pie -Wl,-z,max-page-size=16384 \
    packets.c main.c conev.c proxy.c desync.c mpool.c extend.c -o "$(cygpath -m "$O/libbyedpi.so")")
  # Для 32 бит и x86 Go под Android собирается только вместе с компилятором NDK.
  (cd wg; export GOOS=android GOARCH=$4 GOARM=7 CGO_ENABLED=1 CC="$(cygpath -m "$N/clang.exe") --target=$3"; wg "$(cygpath -m "$O/libkoewg.so")")
done
mkdir -p "$R/assets/access/licenses"; cd "$R"
cp "$W/work/tw/docs/tor.txt" assets/access/licenses/tor.txt; cp "$W/work/tw/docs/lyrebird.txt" assets/access/licenses/lyrebird.txt
cp "$W/work/bye/LICENSE" assets/access/licenses/byedpi.txt; cp "$W/work/wg/LICENSE" assets/access/licenses/wireproxy.txt
ls -la $X $J/*
