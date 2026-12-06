#!/bin/bash
# Gera app/kuroshio.apk a partir desta pasta, sem Gradle nem Android Studio.
# Uso (Git Bash):  bash android/build.sh <versionCode> <versionName>
# Antes de gerar uma versão nova: subir APK_VERSION em MainActivity.java para o mesmo versionCode
# e atualizar "apk"/"apk_name" em version.json.
# A chave de assinatura fica FORA do repositório (../android_keys). Sem ela não dá para atualizar o APK instalado.
set -e
CODE=${1:?versionCode}; NAME=${2:?versionName}
HERE=$(cd "$(dirname "$0")" && pwd); APP=$(dirname "$HERE"); KEYS=$(cygpath -m "$(dirname "$APP")/android_keys")
SDK="${ANDROID_SDK:-$LOCALAPPDATA/Android/Sdk}"; BT="$SDK/build-tools/29.0.0"; JAR="$SDK/platforms/android-29/android.jar"
export JAVA_HOME="${JAVA_HOME:-/f/TradingLab_Git/.venv/android-jdk/zulu8.98.0.111-ca-fx-jdk8.0.512-win_i686}"; export PATH="$JAVA_HOME/bin:$PATH"
grep -q "APK_VERSION = $CODE;" "$HERE/src/pt/kuroshio/app/MainActivity.java" || { echo "APK_VERSION em MainActivity.java tem de ser $CODE"; exit 1; }
OUT="$HERE/build"; rm -rf "$OUT"; mkdir -p "$OUT/obj" "$OUT/dex"
"$BT/aapt2.exe" compile --dir "$HERE/res" -o "$OUT/res.zip"
"$BT/aapt2.exe" link -I "$JAR" --manifest "$HERE/AndroidManifest.xml" -o "$OUT/base.apk" \
  --min-sdk-version 21 --target-sdk-version 29 --version-code "$CODE" --version-name "$NAME" "$OUT/res.zip"
javac -nowarn -source 8 -target 8 -bootclasspath "$JAR" -d "$OUT/obj" $(find "$HERE/src" -name '*.java')
"$BT/d8.bat" --release --min-api 21 --lib "$JAR" --output "$OUT/dex" $(find "$OUT/obj" -name '*.class')
python -c "import zipfile,sys;z=zipfile.ZipFile(sys.argv[1],'a');z.write(sys.argv[2],'classes.dex');z.close()" "$OUT/base.apk" "$OUT/dex/classes.dex"
"$BT/zipalign.exe" -f 4 "$OUT/base.apk" "$OUT/aligned.apk"
"$BT/apksigner.bat" sign --ks "$KEYS/kuroshio.jks" --ks-key-alias kuroshio --ks-pass "file:$KEYS/password.txt" --out "$APP/kuroshio.apk" "$OUT/aligned.apk"
"$BT/apksigner.bat" verify --print-certs "$APP/kuroshio.apk" | head -3
rm -rf "$OUT"; echo "OK: $APP/kuroshio.apk (versão $NAME, código $CODE)"
