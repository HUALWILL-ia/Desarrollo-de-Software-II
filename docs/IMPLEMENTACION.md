# Implementación local HU01–HU10

## Referencias y conservación
Se revisó el PDF original (incluido en esta carpeta) y las diez capturas suministradas. Base: 686c396. La implementación original no era solo estática: tenía SQLite, proyectos, certificaciones, perfil y cámara. Se preservó como entrada legacy, sin migrar automáticamente sus ejemplos a usuarios Firebase.

## Alcance de esta sesión
Los módulos de las diez historias tienen implementación y rutas conectadas. La base se conserva en `feature/integracion-local-HU01-HU10` y HU11 tiene su propia rama. Después de la validación local, el usuario autorizó publicar e integrar la entrega completa en `main`, que es ahora la versión compartida del equipo. También se actualizó la carpeta original. No se desplegó Firebase ni se crearon PR. Las historias iniciales no se presentan como desarrolladas retrospectivamente en ramas individuales.

## Matriz de implementación y revisión
| HU | Código principal | Verificación automatizada actual | Pendiente manual/externo |
|---|---|---|---|
| 01 | auth/domain, auth/data, auth/presentation, core/router | Validadores, guardias, formulario; registro/login/reset en Auth Emulator; rol inmutable en reglas | Persistencia al cerrar proceso Android y cuenta Firebase real |
| 02 | portfolio/domain/portfolio, presentation/profile_edit_page | Longitudes/tecnologías/GitHub y reglas de propietario/privacidad | Editar datos completos en dispositivo y medir latencia <5 s |
| 03 | projects/presentation/project_edit_page, AppStore | Categorías, HTTPS, límites y slots 0–19 en reglas | Concurrencia entre dos dispositivos |
| 04 | portfolio/domain/photo, profile_page y Storage rules | Recorte/compresión; Storage rechaza >1 MB, MIME incorrecto y propietario ajeno | Cámara física, permisos denegados, progreso real e iOS |
| 05 | search/presentation/search_page, TalentFilter | Filtros AND y suspensión; páginas remotas de 20 | Carga masiva, resultados distribuidos en varias páginas y latencia |
| 06 | portfolio/domain/contact, profile_page | Privacidad de opciones mailto/tel y asunto; creación autorizada de reporte | Apertura efectiva de apps de correo/marcador |
| 07 | core/data/app_store | Cola durable por UID, lectura de última versión local, proyectos pendientes/eliminados | Reconexión física y resolución entre varios relojes/dispositivos |
| 08 | favorites/presentation/favorites_page, profile_page | Persistencia/orden en Hive, reglas por empresa, deshacer implementado | Favoritos concurrentes y suspensión estando offline |
| 09 | admin/presentation/admin_page, firestore.rules | Exclusión por rutas y reglas; moderar exige log atómico y motivo | Usabilidad del panel con administrador real |
| 10 | settings, notifications/data, core/widgets/app_text, functions | Persistencia de idioma/tema/escala; carga y sintaxis de Functions | Quechua completo revisado por nativo, FCM físico, política de entrega/reintentos |

La cobertura no equivale a aprobar todos los criterios de aceptación. En particular, no se garantiza todavía el SLA offline <30 s bajo carga, conflicto de favoritos entre dispositivos ni traducción completa de todos los mensajes dinámicos.

## Decisiones técnicas
- Administrador solo por custom claim `role: admin`. Los roles públicos student/company se crean una vez en users; no son editables por el cliente.
- Perfil público y documento de contacto privado separados. Solo datos explícitamente compartidos se copian al perfil público.
- Se preserva SQLite sin migración destructiva. La nueva aplicación usa Hive para caché y cola por UID.
- Los proyectos usan identificadores UID_slot de 0 a 19 para que el backend haga cumplir el máximo de 20. Las eliminaciones conservan versión como tombstone para no resucitar una edición antigua.
- La cola reintenta cada 10 s y cada llamada remota tiene timeout de 8 s. Los errores de autorización son visibles y no se presentan como guardados remotos.
- Caché pública acotada a 50 perfiles; catálogo paginado y filtros sobre las páginas ya cargadas. Se puede solicitar más páginas cuando no hay coincidencias.
- Se mantiene el nombre de paquete Dart `ejemplos` y el applicationId Android original para evitar romper importaciones/plataformas antes de acordar identidad definitiva.
- El glosario quechua es inicial; no se atribuye validación a un hablante nativo.

## Evidencias de ejecución
- Flutter analyze: sin incidencias tras corregir errores/lints detectados.
- Flutter test --coverage: 15 pruebas aprobadas en la ejecución registrada; incluye unidades, Hive real en directorio temporal y widget de registro.
- Firestore Emulator 1.22.0: prueba de reglas aprobada; cubre escalada de rol, propiedad, privacidad, límites, favoritos y auditoría.
- Auth y Storage Emulator: prueba aprobada de alta, login, recuperación y rechazo de imágenes no autorizadas.
- Functions: dependencias instaladas con lockfile, auditoría npm sin vulnerabilidades reportadas; `node --check` y carga de los dos exports correctas. No se desplegaron ni se probó envío FCM real.
- Flutter build web --no-wasm-dry-run: compilación correcta. También compilación con USE_EMULATORS=true.
- Flutter build apk --debug: APK generado en build/app/outputs/flutter-apk/app-debug.apk. Es depuración, no release firmado para distribución.
- Revisión web: carga de login/registro y semántica accesible comprobadas; la automatización por DOM no se usa como evidencia de un flujo de registro completo.

## Incidencias del entorno resueltas/identificadas
- Gradle no confiaba en el certificado de la red: para la compilación se creó un truststore temporal con las 126 raíces públicas ya confiables en Windows; no se desactivó TLS ni se cambió el almacén global. En otra máquina puede no ser necesario.
- La caché Kotlin estaba en D: y los plugins Pub en C:, causando `different roots`. Se deshabilitó compilación incremental Kotlin en el proyecto.
- permission_handler exige compileSdk 37; se ajustó el proyecto a esa versión instalada.
- Los emuladores heredaban Java 8 por PATH: se ejecutaron con el JDK 25 incluido en Android Studio. Para iniciar Firebase CLI usar un JDK >=21.
- El runtime de Storage rechazó BOM UTF-8: los archivos de reglas se guardaron sin BOM.
- npm usó certificados de Windows con NODE_OPTIONS=--use-system-ca, sin desactivar verificación. Se fijó una dependencia transitiva compatible con Node 22+.
- Flutter pub resuelve paquetes pero advierte que Windows necesita Modo de desarrollador para symlinks. No se modificó esa opción del sistema.

## Scrumban y continuidad
Cinco sprints de dos semanas; Backlog → Por hacer → En curso → En revisión → Hecho; WIP máximo dos tareas por persona. No marcar Hecho sin revisión del compañero, prueba asociada y aceptación real. Sprints 1–2: análisis/fundamentos; 3: HU01; 4: HU02/03/04/05/06; 5: HU07/08/09/10 e integración. El código adelantado no sustituye la revisión ni las pruebas de campo.

## Para el compañero
Clonar o actualizar `main` y ejecutar los comandos del README. Revisar primero reglas/privacidad y la cola, después flujos y adaptación móvil. Probar con dos estudiantes, una empresa y un admin sintéticos. Revisar qué textos faltan en el glosario y comprobar lector de pantalla, contraste y texto grande. Para uso real faltan configuración Firebase autorizada, despliegue explícito, keystore release y prueba de usabilidad con cinco personas. Las siguientes funcionalidades deben mantener sus propias ramas y revisiones; publicar código no equivale a desplegar el backend.

## Cobertura de esta ejecucion
LCOV: 613/1412 lineas ejecutadas (43.4%). La cobertura global sigue siendo parcial; no sustituye pruebas de dispositivo, rendimiento y FCM.
