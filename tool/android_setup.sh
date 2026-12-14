#!/usr/bin/env bash
# Applies app identity, SDK levels, launcher icon, edge-to-edge theme and the
# release signing config to the platform folder that `flutter create` produced.
set -euo pipefail

APP_ID="${APP_ID:?APP_ID missing}"
APP_NAME="${APP_NAME:?APP_NAME missing}"
GRADLE_KTS=android/app/build.gradle.kts
GRADLE_GROOVY=android/app/build.gradle

if [ -f "$GRADLE_KTS" ]; then
  sed -i "s|namespace = \"[^\"]*\"|namespace = \"${APP_ID}\"|" "$GRADLE_KTS"
  sed -i "s|applicationId = \"[^\"]*\"|applicationId = \"${APP_ID}\"|" "$GRADLE_KTS"
  sed -i 's|minSdk = flutter.minSdkVersion|minSdk = 24|' "$GRADLE_KTS"
  GRADLE_FILE="$GRADLE_KTS"
else
  sed -i "s|namespace \"[^\"]*\"|namespace \"${APP_ID}\"|" "$GRADLE_GROOVY"
  sed -i "s|applicationId \"[^\"]*\"|applicationId \"${APP_ID}\"|" "$GRADLE_GROOVY"
  sed -i 's|minSdkVersion flutter.minSdkVersion|minSdkVersion 24|' "$GRADLE_GROOVY"
  GRADLE_FILE="$GRADLE_GROOVY"
fi

# flutter create emits the Kotlin package directory from --org; move it to
# match the real applicationId so R/BuildConfig resolve.
OLD_PKG_DIR=android/app/src/main/kotlin/com/lizhiyu/glass_browser
NEW_PKG_DIR=android/app/src/main/kotlin/$(echo "$APP_ID" | tr '.' '/')
if [ -d "$OLD_PKG_DIR" ] && [ "$OLD_PKG_DIR" != "$NEW_PKG_DIR" ]; then
  mkdir -p "$NEW_PKG_DIR"
  for f in "$OLD_PKG_DIR"/*.kt; do
    [ -e "$f" ] || continue
    sed "s|^package .*|package ${APP_ID}|" "$f" > "$NEW_PKG_DIR/$(basename "$f")"
  done
  rm -rf "$OLD_PKG_DIR"
fi

MANIFEST=android/app/src/main/AndroidManifest.xml
sed -i "s|android:label=\"[^\"]*\"|android:label=\"${APP_NAME}\"|" "$MANIFEST"
if ! grep -q 'android.permission.INTERNET' "$MANIFEST"; then
  sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <application|' "$MANIFEST"
fi

# Flat PNG launcher icons in every density bucket; drop the adaptive XML so the
# PNGs are what actually renders.
rm -rf android/app/src/main/res/mipmap-anydpi-v26
for dens in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  DIR="android/app/src/main/res/mipmap-$dens"
  mkdir -p "$DIR"
  cp "assets/icon/ic_launcher_$dens.png" "$DIR/ic_launcher.png"
done

# Edge-to-edge from the very first frame: Dart-side SystemChrome only takes
# effect after Flutter renders, so the launch theme has to be transparent too.
RES=android/app/src/main/res
cp android-overlay/values/styles.xml "$RES/values/styles.xml"
mkdir -p "$RES/values-v27"
cp android-overlay/values-v27/styles.xml "$RES/values-v27/styles.xml"

# Release signing from the Actions secrets.
if [ -n "${KEYSTORE_BASE64:-}" ]; then
  echo "$KEYSTORE_BASE64" | base64 -d > android/release.keystore
  cat > android/key.properties <<EOF
storeFile=release.keystore
storePassword=${KEYSTORE_PASSWORD}
keyAlias=${KEY_ALIAS}
keyPassword=${KEY_PASSWORD}
EOF
fi

# Gradle: no lint task (AGP lint is irrelevant to the artifact and slow), plus
# a bigger heap and the build cache.
ROOT_GRADLE=android/build.gradle.kts
[ -f "$ROOT_GRADLE" ] || ROOT_GRADLE=android/build.gradle
cat >> "$ROOT_GRADLE" <<'EOF'

subprojects {
    tasks.configureEach {
        if (name.startsWith("lint")) {
            enabled = false
        }
    }
}
EOF
printf '\norg.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=1G\norg.gradle.parallel=true\norg.gradle.caching=true\norg.gradle.configureondemand=true\n' >> android/gradle.properties

if [ -n "${KEYSTORE_BASE64:-}" ]; then
  if [ -f "$GRADLE_KTS" ]; then
    python3 - "$GRADLE_KTS" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
src = src.replace(
    "android {",
    """import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {""",
    1,
)
src = src.replace(
    "    buildTypes {",
    """    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {""",
    1,
)
src = src.replace(
    "        release {",
    """        release {
            signingConfig = signingConfigs.getByName("release")""",
    1,
)
open(path, "w").write(src)
PY
  fi
fi

echo "--- manifest ---"
cat "$MANIFEST"
echo "--- gradle signing block ---"
grep -n "signingConfig\|keyAlias" "$GRADLE_FILE" || echo "(gradle signing not injected)"
