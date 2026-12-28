#!/bin/bash
# Собирает тестовое расширение и репозиторий: build.sh <Suwayomi.jar> <папка> <версия>.
# Ключ подписи создаётся тут же и годится только для проверки.
set -e
HERE=$(cd "$(dirname "$0")" && pwd); JAR=$1; OUT=$2; CODE=$3
BT=$(ls -d "$ANDROID_HOME"/build-tools/* | tail -1); AJ=$(ls "$ANDROID_HOME"/platforms/*/android.jar | tail -1)
w() { cygpath -m "$1"; }
mkdir -p "$OUT/cls" "$OUT/repo/apk" "$OUT/repo/icon"; cd "$OUT"
javac -nowarn -encoding UTF-8 --release 17 -cp "$(w "$JAR");$(w "$AJ")" -d cls "$(w "$HERE/TestSource.java")" 2>&1 | grep -v "^Note" || true
java -cp "$(w "$BT/lib/d8.jar")" com.android.tools.r8.D8 --min-api 24 --lib "$(w "$AJ")" --classpath "$(w "$JAR")" --output . $(find cls -name '*.class')
sed "s/__CODE__/$CODE/g" "$HERE/AndroidManifest.xml" > AndroidManifest.xml
mkdir -p res/values; echo '<resources><string name="app_name">Tachiyomi: Тест источник</string></resources>' > res/values/strings.xml
"$BT/aapt2.exe" compile -o res.zip --dir res
"$BT/aapt2.exe" link -o raw.apk res.zip -I "$(w "$AJ")" --manifest AndroidManifest.xml
python -c "import zipfile;zipfile.ZipFile('raw.apk','a').write('classes.dex')"
"$BT/zipalign.exe" -f 4 raw.apk al.apk
[ -f t.p12 ] || keytool -genkeypair -keystore t.p12 -storetype PKCS12 -storepass testtest -alias t -keyalg RSA -dname CN=Test -validity 9000 2>/dev/null
java -jar "$(w "$BT/lib/apksigner.jar")" sign --ks t.p12 --ks-pass pass:testtest --out repo/apk/test.apk al.apk
FP=$(java -jar "$(w "$BT/lib/apksigner.jar")" verify --print-certs repo/apk/test.apk | sed -n 's/.*SHA-256 digest: //p' | head -1)
cp "$HERE/../../../assets/icon.png" repo/icon/app.koeshelf.testext.png 2>/dev/null || true
printf '[{"name":"Tachiyomi: Тест источник","pkg":"app.koeshelf.testext","apk":"test.apk","lang":"ru","code":%s,"version":"1.4.%s","nsfw":0,"sources":[{"name":"Тест источник","lang":"ru","id":"%s","baseUrl":"http://127.0.0.1:45680"}]}]' $CODE $CODE "$(python -X utf8 -c "import hashlib;print(int.from_bytes(hashlib.md5('тест источник/ru/1'.encode()).digest()[:8],'big') & (2**63-1))")" > repo/index.min.json
printf '{"meta":{"name":"Тест репозиторий","shortName":"Тест","website":"http://127.0.0.1:45680","signingKeyFingerprint":"%s"}}' "$FP" > repo/repo.json
echo ok
