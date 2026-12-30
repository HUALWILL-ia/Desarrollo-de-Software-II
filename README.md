# Llank’ay

Aplicación Flutter de portafolios UNSAAC para vincular estudiantes con empresas de Cusco.

## Estado y alcance
La versión compartida en `main` incluye los módulos HU01–HU10 y HU11 (prácticas cercanas). Hay pruebas Flutter, pruebas de reglas Firestore y pruebas de Auth/Storage en emuladores. Firebase real no se ha desplegado. La entrega aún requiere revisión funcional en dispositivo, revisión lingüística del quechua y validación FCM real. No es una certificación de todos los criterios de aceptación.

## Tecnologías y requisitos
Flutter 3.47.5 / Dart 3.13.4; Riverpod, go_router, Firebase Auth/Firestore/Storage/Messaging, Hive, image_picker, permission_handler, image y url_launcher. Versiones exactas en pubspec.lock. Android compileSdk 37, JDK 21+ compatible con Gradle 9.3.1. Windows necesita Modo de desarrollador para enlaces simbólicos de plugins. Node 22+ para Functions; Firebase CLI y Java 21+ para emuladores.

## Instalación
```sh
git clone https://github.com/HUALWILL-ia/Desarrollo-de-Software-II.git
cd Desarrollo-de-Software-II
flutter pub get
flutter run -d chrome
```
El proyecto actualizado se obtiene clonando el repositorio, en su rama predeterminada `main`. Si ya tienes una copia, guarda primero tus cambios y actualiza con `git pull --ff-only origin main` desde esa rama. Sin Firebase configurado, el login se muestra y explica la ausencia de backend; no simula cuentas ni éxito de operaciones.

## Firebase real
La app se conecta a un proyecto Firebase propio en el plan gratuito Spark, sin tarjeta. El identificador Android es `pe.edu.unsaac.llankay`. La configuración no está en el repositorio: cada integrante genera `firebase.local.json` (en `.gitignore`) a partir del `google-services.json` del proyecto.
```powershell
powershell -ExecutionPolicy Bypass -File tool\generar_firebase_local.ps1 "$env:USERPROFILE\Downloads\google-services.json"
flutter run --dart-define-from-file=firebase.local.json
```
Creación del proyecto, publicación de reglas y problemas frecuentes: [docs/FIREBASE.md](docs/FIREBASE.md). Storage y Functions exigen el plan Blaze, por eso no se usan. El registro público solo admite estudiante o empresa, con rol inmutable en `users`. El administrador requiere el custom claim `role: admin`, asignado desde un entorno administrativo de confianza y nunca desde la app.

## Ejecución local con emuladores
No requiere credenciales de producción. Todos los datos son sintéticos y se guardan solo en los emuladores.
```sh
firebase emulators:start --project demo-llankay --only auth,firestore,storage
flutter run -d chrome --dart-define=USE_EMULATORS=true
```
Para el emulador Android usar `--dart-define=EMULATOR_HOST=10.0.2.2`. Para teléfono físico usar la IP local del equipo y configurar acceso a los emuladores solo en una red de pruebas. El permiso HTTP está habilitado únicamente en el manifiesto debug. FCM no se simula como operativo: no existe emulador FCM.

## Historias implementadas en código
| Historia | Implementación | Validación pendiente |
|---|---|---|
| HU01 | Registro, login, recuperación, **verificación de correo** (app y reglas), sesión Firebase, roles y guardias | Flujo Android y persistencia tras matar proceso |
| HU02 | Editor, resumen 300, 1–15 tecnologías, GitHub, contactos privados por defecto | Latencia del catálogo en red real |
| HU03 | Crear/editar/eliminar, cuatro categorías, artículo, límites 80/500 y 20 slots | Usabilidad y concurrencia entre dispositivos |
| HU04 | Permiso cámara, galería, recorte cuadrado, compresión <=1 MB, preview/progreso. Sin Storage: avatar de 256 px (<=40 KB) guardado en el perfil | Cámara/galería físicas y permisos iOS |
| HU05 | Debounce 300 ms, filtros combinados, paginación remota de 20, estado vacío | Volumen y rendimiento en dispositivo |
| HU06 | Perfil, contacto mailto/tel por privacidad y reportes | Apps de correo/marcador físicas |
| HU07 | Caché pública acotada a 50, cola Hive por UID, reintento periódico y versiones | Reconexión y conflictos multi-dispositivo bajo carga |
| HU08 | Favoritos persistentes, orden, quitar/deshacer y ocultación de suspendidos | Consistencia entre varios dispositivos |
| HU09 | Panel, búsqueda, motivo obligatorio, reactivación, reportes y auditoría atómica | Revisión del flujo completo con cuenta admin real |
| HU10 | Glosario quechua inicial, tema, escala accesible, permisos FCM y funciones de envío | Revisión lingüística, cobertura completa de textos y entrega push física |

## Arquitectura y carpetas
- `lib/core/`: arranque, tema, rutas, AppStore, componentes comunes y glosario.
- `lib/features/auth/`: dominio, repositorio Firebase y presentación.
- `lib/features/portfolio/domain/`: validación, filtros, contactos y procesamiento de foto.
- `lib/features/*/presentation/`: portafolio, proyectos, búsqueda, favoritos, moderación y ajustes.
- `lib/features/notifications/data/`: recepción FCM y gestión de tokens.
- `functions/`: disparadores de favoritos/moderación para notificaciones.
- `firestore.rules`, `storage.rules`: autorización por rol/propietario y validaciones del backend.
- `test/`: pruebas Flutter y de emuladores.
- `docs/`: proyecto integrador, decisiones y evidencia.

El prototipo local con SQLite de la Sesión 7 (`lib/legacy_app.dart`, `lib/screens/`, `lib/data/`…) se retiró en la fase 6: la app multiusuario con Firebase lo reemplaza por completo y su historial sigue en Git.

## Offline y privacidad
Hive conserva caché pública, favoritos y operaciones pendientes por UID; las lecturas locales nunca mezclan contactos privados entre cuentas. Las escrituras pendientes se procesan en orden con transacciones por versión. El dispositivo debe protegerse con su bloqueo del sistema: Hive no está cifrado. La cola conserva operaciones rechazadas, muestra error y permite reintentar; no afirma que se guardaron remotamente. Los contactos sin autorización no se publican en el perfil; solo el propietario puede leer el documento privado.

## Pruebas
```sh
flutter analyze
flutter test --coverage
# Con emuladores activos:
node --test --test-concurrency=1 test/firebase/rules.test.mjs test/firebase/services.test.mjs
npm --prefix functions ci --ignore-scripts
npm --prefix functions run check
flutter build web --no-wasm-dry-run
flutter build apk --debug
```
Las pruebas Firebase REST usan solo localhost y demo-llankay; borran los documentos del emulador de ese proyecto. Nunca apuntarlas a producción. La evidencia y las limitaciones se registran en [IMPLEMENTACION](docs/IMPLEMENTACION.md).

## Notificaciones y Functions
Hay disparadores para favorito nuevo y cambio de estado del perfil. Requieren despliegue autorizado de Functions/FCM, configuración del proyecto y dispositivo compatible; escribir los archivos no los activa. Functions usa dependencias fijadas con lockfile. No se almacenan credenciales en el repositorio.

## Git y contribución
La entrega completa se integró en `main` por solicitud del usuario, para que el compañero trabaje sobre la versión compartida. Se conservan las ramas históricas `feature/integracion-local-HU01-HU10` y `feature/HU11-practicas-cercanas`; esto no implica que HU01–HU10 se hayan desarrollado en ramas individuales. Para nuevos cambios, crear una rama de funcionalidad desde una base actualizada y preparar su revisión según [CONTRIBUTING](CONTRIBUTING.md). Esta integración no autoriza automáticamente futuras fusiones ni despliegues.

### Cuentas de prueba locales
Con los emuladores activos:
```sh
npm --prefix functions ci --ignore-scripts
npm --prefix functions run seed:emulator
```
Se crean únicamente en localhost: `student@example.invalid`, `company@example.invalid` y `admin@example.invalid`, contraseña sintética común `Synthetic123`. El script no admite proyectos de producción. Sus datos están identificados como DEMO/sintéticos; el administrador recibe su claim desde Admin SDK del emulador.

## APK para el celular
APK de release firmado con un keystore propio (fuera de Git) y con la configuración de Firebase incluida al compilar. Pasos, verificación de la firma e instalación: [docs/RELEASE.md](docs/RELEASE.md).
```powershell
flutter build apk --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=firebase.local.json
```

## Comentarios en proyectos
Cada proyecto tiene un botón **Comentarios** que abre la conversación en tiempo real. Comentan estudiantes y empresas con el correo verificado, hasta 500 caracteres. El autor edita o borra su comentario, el dueño del proyecto puede borrar cualquiera de su proyecto y el administrador puede ocultarlos con motivo auditado. Las reglas (`match /comments`) comprueban el autor, su rol en `users`, que el proyecto exista y esté activo, y que `projectOwnerId` sea el dueño real. Requiere conexión: los comentarios no pasan por la cola offline.

## Avisos dentro de la app (sin Cloud Functions)
La campana de la barra superior muestra cuántos avisos hay sin leer y abre la lista: «Empresa X comentó tu proyecto» y «Empresa X guardó tu perfil en favoritos». Se marcan como leídos al abrirlos (o todos a la vez) y se borran deslizando. Como el plan Spark no permite Functions, el aviso lo crea quien provoca el evento, en la misma escritura: el comentario va en un batch y el favorito en la transacción de sincronización. Las reglas usan `getAfter()` para comprobar que el evento existe y es de quien firma el aviso, con id determinista (`c_<comentario>`, `f_<empresa>_<perfil>`) para que no haya duplicados. El dueño solo puede cambiar `read` o borrar. `functions/index.js` queda como alternativa con push FCM si el proyecto pasa a Blaze.

## Prácticas cercanas (HU11)
Las empresas guardan su sede y publican ofertas presenciales, híbridas o remotas. Los estudiantes eligen una zona o solicitan ubicación del dispositivo para consultar ofertas por distancia. Su origen no se publica. [Uso, privacidad y pruebas](docs/HU11-practicas-cercanas.md). El script de emuladores incluye una sede/oferta sintética identificada como DEMO.

## Revisión de diseño y ubicación
Se mantiene OpenStreetMap. El selector incorpora búsqueda explícita de direcciones con Photon, alternativas al GPS, mensajes de permisos y confirmación del punto elegido. Hay navegación con etiquetas, tema claro/oscuro más consistente y filtros de ofertas por texto/modalidad. Consulta [diagnóstico, APIs y pruebas](docs/DISENO-Y-UBICACION.md).
