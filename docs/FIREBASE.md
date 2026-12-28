# Conexión con Firebase real

Esta guía conecta Llank'ay a un proyecto Firebase propio, en el plan
gratuito **Spark**: no hace falta registrar una tarjeta.

| Servicio | Plan Spark | Uso en Llank'ay |
|---|---|---|
| Authentication (correo y contraseña) | Sí | Registro, sesión, recuperación y verificación de correo |
| Cloud Firestore | Sí (cuota gratuita diaria) | Perfiles, proyectos, favoritos, reportes, ofertas y comentarios |
| Cloud Storage | **No**: exige Blaze desde 2026 | La foto de perfil (256 px, 40 KB o menos) se guarda en `profiles/{uid}.photo` |
| Cloud Functions | **No**: exige Blaze | Las notificaciones no se envían desde el servidor |
| Cloud Messaging (recepción) | Sí | El cliente puede registrar el token; el envío necesita un servidor |

## 1. Crear el proyecto (una sola vez, el responsable del backend)

1. Abre <https://console.firebase.google.com> y elige **Crear un proyecto**.
   Nombre: `llankay`. Firebase agrega un sufijo al ID, por ejemplo
   `llankay-1a2b3`. Google Analytics no hace falta.
2. **Authentication → Comenzar → Correo electrónico/contraseña → Habilitar**
   (solo la primera opción, no «vínculo por correo»).
3. **Firestore Database → Crear base de datos**:
   - Edición **Standard**.
   - Ubicación `southamerica-west1` (Santiago), la más cercana a Cusco. **No se
     puede cambiar después.**
   - Modo **producción**. Las reglas reales se publican en el paso 5.
4. **Configuración del proyecto → Tus apps → Android**:
   - Nombre del paquete: `pe.edu.unsaac.llankay`
   - Apodo: `Llank'ay Android`
   - SHA-1 de depuración (opcional, pero útil para restringir la clave):
     ```powershell
     & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" '-J-Duser.language=en' -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android | Select-String SHA1
     ```
   - Descarga `google-services.json`. **No lo copies dentro del proyecto**
     (está en `.gitignore`): solo se usa para generar la configuración local.
5. **Miembros:** Configuración del proyecto → Usuarios y permisos → agrega al
   compañero con el rol **Editor**.

## 2. Configuración local (cada integrante)

```powershell
powershell -ExecutionPolicy Bypass -File tool\generar_firebase_local.ps1 "$env:USERPROFILE\Downloads\google-services.json"
flutter run --dart-define-from-file=firebase.local.json
```

El script crea `firebase.local.json`, que también está en `.gitignore`. El
compañero puede recibir ese archivo, o el `google-services.json`, por un canal
privado. La API key de una app Android no da acceso por sí sola: lo que protege
los datos son las reglas de Firestore. Aun así, no se publica en el repositorio,
para no recibir alertas de *secret scanning* y para poder rotarla sin
reescribir el historial.

En VS Code se puede agregar a `.vscode/launch.json`:

```json
{ "name": "Llank'ay (Firebase real)", "request": "launch", "type": "dart",
  "args": ["--dart-define-from-file=firebase.local.json"] }
```

## 3. Publicar reglas e índices

```powershell
npx -y firebase-tools@15 login
npx -y firebase-tools@15 deploy --only firestore:rules,firestore:indexes --project ID_DEL_PROYECTO
```

`firebase.json` también declara Storage y Functions, pero `--only firestore`
publica solo las reglas y los índices de Firestore. Cada cambio en
`firestore.rules` se vuelve a publicar con el mismo comando, después de pasar
las pruebas de reglas en el emulador.

## 4. Verificación de correo

Al registrarse, la app envía un enlace de verificación (en español) y lleva a
la pantalla **Verifica tu correo**. Esa pantalla comprueba cada 6 segundos si
el usuario ya abrió el enlace, y tiene los botones «Ya verifiqué», «Reenviar
correo» (con espera de 60 s) y «Usar otra cuenta».

La verificación no depende solo de la interfaz. En `firestore.rules`, la
función `verified()` exige `request.auth.token.email_verified == true` para:

- crear o editar perfiles, contactos, proyectos, favoritos, reportes, sedes y
  ofertas;
- leer perfiles, proyectos y ofertas de **otros** usuarios.

Sin verificar solo se puede crear el documento `users/{uid}` (lo necesita el
registro) y leer los datos propios. El administrador queda exento porque su
rol viene de un *claim* firmado.

Para personalizar el correo: Authentication → Plantillas → Verificación de
dirección de correo electrónico (nombre del remitente «Llank'ay»).

## 5. Cuenta de administrador

El rol `admin` no se elige en el registro: es un *custom claim* firmado por
Firebase, y solo lo puede asignar el Admin SDK con una cuenta de servicio. El
procedimiento está en la sección de administración del README. La cuenta de administrador debe crearse con `emailVerified: true`; si no, la app la enviará a la pantalla de verificación.

## Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| El login dice «Firebase no está configurado» | Se ejecutó `flutter run` sin el archivo | Agregar `--dart-define-from-file=firebase.local.json` |
| «Faltan valores en firebase.local.json» | Archivo incompleto o con `REEMPLAZAR` | Regenerarlo con el script |
| `PERMISSION_DENIED` al guardar | Reglas sin publicar, o correo sin verificar | Paso 3; verificar el correo |
| «google-services.json no tiene una app Android con el paquete…» | La app se registró con otro paquete | Registrar `pe.edu.unsaac.llankay` |
| `CONFIGURATION_NOT_FOUND` al registrarse | Correo/contraseña no habilitado | Paso 1.2 |
