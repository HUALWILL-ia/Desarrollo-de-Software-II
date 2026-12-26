# Implementación y revisión

## Diagnóstico
Base original: commit 686c396. No era solamente estática: usa SQLite para proyectos/certificaciones, SharedPreferences para perfil, image_picker para foto y formularios existentes. No tenía Firebase, Riverpod, go_router ni Hive; el test era el contador de plantilla. No había develop remoto ni otras ramas de funcionalidades al clonar. Flutter/Dart están instalados.

## Decisiones
- Conservar el arranque local como legacy_app.dart sin conectarlo con cuentas Firebase: sus datos son globales al dispositivo y no tienen UID.
- Mantener el nombre interno de paquete ejemplos para no romper imports/plataformas durante los fundamentos.
- Usar resolución de Pub compatible con SDK instalado; no actualizar dependencias heredadas sin necesidad.
- Preparar AuthRepository y roles mediante custom claims; bloquear registro hasta disponer del servicio confiable. No asignar admin desde registro ni fingir conexión.
- Priorizar un flujo completo por historia. No considerar adaptadores o dependencias como historias terminadas.

## Scrumban
Cinco sprints de dos semanas. Tablero: Backlog → Por hacer → En curso → En revisión → Hecho. Máximo dos tareas en curso por persona. Siguiendo el PDF: sprints 1–2 análisis/prototipos/fundamentos; sprint 3 HU01; sprint 4 HU02, HU03, HU04, HU05, HU06; sprint 5 HU07, HU08, HU09, HU10, integración. Confirmar capacidad real antes de comprometer todas las historias.

## Próximos incrementos
1. HU01: servicio de registro con rol estudiante/empresa, claims, reglas probadas en Emulator Suite, formularios y redirecciones, recuperación y persistencia de sesión.
2. HU02/03: perfiles por UID, contacto privado en documento separado, proyectos por propietario, validaciones del PDF y migración explícita de SQLite.
3. HU04: permisos, recorte, compresión <=1 MB, progreso y Storage protegido.
4. HU05/06/08: catálogo paginado, debounce, filtros combinados, contacto por privacidad, reportes y favoritos por empresa.
5. HU07: caché Hive de 50 perfiles, cola por UID, orden, versiones y reconexión.
6. HU09/10: moderación auditada, motivos, español/quechua revisado por hablante, accesibilidad y FCM.

Cada historia debe crearse desde develop revisado y contar con pruebas, documentación y PR propio. No integrar avances importantes sin revisión del compañero.

## Configuración externa necesaria
Proyecto Firebase y permisos del propietario; identificadores de aplicaciones; Authentication habilitado; despliegue del servicio seguro de roles/reglas; emuladores Firebase; dispositivo Android; keystore para APK firmado. No enviar contraseñas privadas por chat. La ausencia de configuración impide validar servicios reales, no autoriza a inventar credenciales.

## Revisión del compañero
Comparar feature/fundamentos con develop. Revisar preservación del código local, contrato AuthRepository, política de claims, límites de validación y tema burdeos. El arranque nuevo es una pantalla honesta de estado del incremento, no el producto terminado.

## Evidencias del incremento
- flutter analyze: sin incidencias (14,8 s).
- flutter test: 2 pruebas aprobadas (credenciales y widget de inicio).
- flutter build apk --debug: falló al descargar Gradle por SSLHandshakeException / PKIX path building failed. No se generó APK ni se desactivó validación TLS.
- Resolución de paquetes completada; Flutter advirtió que Windows requiere soporte de enlaces simbólicos (Modo de desarrollador).
- Firebase/Emulator Suite e integración Android: no ejecutadas.
