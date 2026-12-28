# Changelog

## Diseño y cierre
- Registro con confirmación de contraseña, mostrar/ocultar y requisitos en vivo; errores de Firebase Auth en español.
- Logo oficial del proyecto (emblema «LL» con birrete) **vectorizado**: `assets/logo/*.svg`, ícono adaptable de Android en VectorDrawable (con capa monocroma para íconos temáticos), íconos web y logo del login dibujado como vector (`LlankayLogo`).
- Fechas legibles («27 dic 2026, 18:23») y contador «Comentarios (n)» por proyecto.
- La sincronización espera a que el correo esté verificado.
- Retirado el prototipo SQLite de la Sesión 7; el paquete Dart pasa de `ejemplos` a `llankay`.

## Avisos dentro de la app
- Colección `notifications` escrita por el cliente junto con el evento (batch/transacción) y validada con `getAfter()`.
- Campana con contador, pantalla «Avisos», marcar leídos y borrar deslizando.
- Índice `notifications (ownerId, createdAt desc)`.

## Comentarios en proyectos
- Colección `comments` con lectura en tiempo real (50 más recientes) e índice compuesto.
- Hoja «Comentarios» en cada proyecto: publicar, editar, eliminar e insignias de rol y de autor.
- Reglas: autor y rol verificados, proyecto activo, dueño real, 500 caracteres; edición solo del texto; borrado por autor, dueño o admin.

## Foto de perfil sin Storage
- Cloud Storage exige el plan Blaze: el avatar (256 × 256, JPEG de 40 KB o menos) se guarda como data URI en `profiles/{uid}.photo`.
- `photoValid()` en las reglas limita el campo a 60 000 caracteres y al formato `data:image/jpeg;base64`.
- `ProfileAvatar` muestra la foto guardada, una URL antigua o las iniciales.

## Firebase real y verificación de correo
- Proyecto Firebase `llankay-6a7c9` (plan Spark) y applicationId `pe.edu.unsaac.llankay`.
- Configuración local `firebase.local.json` generada desde `google-services.json`; fuera del repositorio.
- Corrección de `jni`/`shared_preferences_android`, que impedía compilar para Android.
- Verificación de correo obligatoria: pantalla `/verify` y función `verified()` en las reglas.

## Entrega compartida en main
- Integración de HU01–HU11 en la versión principal por solicitud del usuario.
- Actualización de la carpeta original y de las instrucciones para el compañero.
- Sin despliegue Firebase ni cambios en los pendientes de validación de producción.

## Incremento local HU01–HU10 — 2026-12-26
- Registro/login/reset con Firebase, roles públicos inmutables y administrador por claim.
- Portafolio con contactos privados, proyectos con categorías e investigación, foto con recorte/compresión y permisos.
- Catálogo, filtros, contacto, reportes, favoritos con deshacer y panel de moderación auditado.
- Caché/cola Hive por usuario, lectura offline y reintentos.
- Preferencias de accesibilidad/tema, glosario quechua inicial, cliente FCM y disparadores Functions.
- Reglas Firestore/Storage y pruebas locales de unidades/widgets/emuladores.
- Compilaciones web y APK debug verificadas; sin subida GitHub, despliegue Firebase ni release firmado.

## 0.1.0 — Fundamentos
- Inspección del PDF/prototipos y conservación del código SQLite anterior.
- Riverpod/go_router, tema burdeos, dependencias Firebase/Hive y documentación de transición.

## HU11 - Prácticas cercanas
- Sede privada de empresa y ofertas con ubicación de publicación, contacto, modalidades y cierre/reapertura.
- GPS bajo permiso o selección en mapa, radio configurable y ubicación del estudiante solo en el dispositivo.
- Reglas de propietario/coordenadas, pruebas de dominio/widgets/emulador y datos DEMO opcionales.

## Diseño y ubicación — revisión UX
- Nuevas superficies, tarjetas, cabeceras, navegación con etiquetas y guía de portafolio basada en contenido real.
- Búsqueda/filtros de ofertas y mapa OpenStreetMap con búsqueda explícita mediante Photon.
- Corrección de permisos GPS Android, proveedor GPS, límites de espera, caché reciente y alternativas sin permiso.
- Pruebas unitarias de ubicación/API y prueba de integración Android reproducible.

## Corrección de textos UTF-8
- Corrección de mensajes con caracteres sustituidos y tildes de los permisos de iOS.
- Configuración UTF-8 del editor y prueba de regresión para tildes, ñ y textos dañados.
- Sin cambios de configuración, credenciales, reglas ni despliegue Firebase; lo continúa el compañero responsable.
