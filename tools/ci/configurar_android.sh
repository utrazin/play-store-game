#!/usr/bin/env bash
# Prepara o runner para exportar Android com o Godot:
# - aponta o Godot para o Android SDK e o JDK do runner (editor settings);
# - garante os pacotes do SDK;
# - cria uma keystore de debug descartável (só para o APK de teste).
# Variáveis: VERSAO (ex. 4.7.2).
set -euo pipefail

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}"
JDK="${JAVA_HOME:?JAVA_HOME não definido; rode actions/setup-java antes}"
MAJOR_MINOR="$(echo "$VERSAO" | cut -d. -f1,2)"

# Pacotes do SDK que o Godot usa para assinar e alinhar o APK.
SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
yes | "$SDKMANAGER" --licenses > /dev/null || true
"$SDKMANAGER" --install "platform-tools" "build-tools;35.0.1" "platforms;android-36" > /dev/null

KEYSTORE="$HOME/debug.keystore"
if [[ ! -f "$KEYSTORE" ]]; then
  keytool -genkeypair -v -keystore "$KEYSTORE" -storepass android -alias androiddebugkey \
    -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" > /dev/null 2>&1
fi

CFG_DIR="$HOME/.config/godot"
mkdir -p "$CFG_DIR"
# O nome do arquivo de configurações do editor mudou entre versões do Godot 4;
# escrevemos os dois para funcionar em qualquer uma.
for nome in "editor_settings-4.tres" "editor_settings-${MAJOR_MINOR}.tres"; do
  cat > "$CFG_DIR/$nome" <<CFG
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$SDK"
export/android/java_sdk_path = "$JDK"
export/android/debug_keystore = "$KEYSTORE"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
CFG
done

{
  echo "GODOT_ANDROID_KEYSTORE_DEBUG_PATH=$KEYSTORE"
  echo "GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey"
  echo "GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android"
} >> "$GITHUB_ENV"
echo "SDK: $SDK | JDK: $JDK | keystore de debug: $KEYSTORE"
