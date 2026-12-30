# APK de release para instalar en un celular

## 1. Keystore (una sola vez)

```powershell
New-Item -ItemType Directory -Force android\keystore | Out-Null
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" '-J-Duser.language=en' -genkeypair -v -keystore android\keystore\llankay-release.jks -storetype JKS -alias llankay -keyalg RSA -keysize 2048 -validity 10000
Copy-Item android\key.properties.example android\key.properties
notepad android\key.properties
```

- La contraseña la elige quien genera el keystore; no se escribe en chats ni
  en el repositorio. Se guarda, con una copia del `.jks`, fuera del equipo.
- `android/keystore/` y `android/key.properties` están en `.gitignore`.

## 2. Autorizar la firma en Firebase

La API key de Android está restringida al paquete y a las huellas SHA-1. La
huella de release es distinta de la de depuración: sin agregarla, el login
falla en el APK firmado.

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" '-J-Duser.language=en' -list -v -keystore android\keystore\llankay-release.jks -alias llankay | Select-String SHA1
```

Google Cloud → APIs y servicios → Credenciales → *Android key* → Apps para
Android → **Agregar** (`pe.edu.unsaac.llankay` + SHA-1 de release). Se deja
también la de depuración.

## 3. Compilar

```powershell
flutter clean
flutter pub get
flutter build apk --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=firebase.local.json
```

Salida: `build/app/outputs/flutter-apk/app-release.apk` (APK universal, sirve
para cualquier celular Android). `build/symbols` guarda los símbolos para
leer errores de la versión ofuscada; no se distribuye.

Comprobar la firma:

```powershell
$bt = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" | Sort-Object Name | Select-Object -Last 1
& "$($bt.FullName)\apksigner.bat" verify --print-certs build\app\outputs\flutter-apk\app-release.apk | Select-String "certificate DN|SHA-1"
```

## 4. Instalar en el celular

**Con cable (recomendado):** activar *Opciones de desarrollador → Depuración
USB*, conectar y aceptar la huella del equipo en el celular.

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb devices
& $adb -d install -r build\app\outputs\flutter-apk\app-release.apk
```

**Sin cable:** enviar el `.apk` (Drive, correo), abrirlo en el celular y
permitir *Instalar apps desconocidas* para esa app.

Si el celular tenía una versión de depuración instalada desde otra PC, Android
rechaza la actualización por firma distinta: desinstalarla antes.
