# HU11 — Prácticas cercanas y ubicación de empresas

## Historia y rama
Como estudiante quiero consultar prácticas próximas a una zona que elija, para encontrar oportunidades accesibles. Como empresa quiero guardar la ubicación de mi sede, publicar ofertas y cerrarlas cuando ya no busque practicantes.

Rama individual: `feature/HU11-practicas-cercanas`, derivada de la integración local HU01–HU10. No cambia retrospectivamente la organización de esas historias. El usuario autorizó posteriormente publicar e integrar la versión completa en `main` para compartirla con su compañero. No se ha autorizado ni ejecutado un despliegue Firebase.

## Uso
1. Empresa: abrir **Mis ofertas de prácticas** en la barra inferior → **Ubicación de mi empresa**. Introducir nombre y dirección; elegir un punto en el mapa o solicitar ubicación del dispositivo; guardar.
2. Empresa: **Publicar prácticas**. La oferta empieza con la ubicación de la sede, que se puede cambiar. Completar título, descripción/requisitos/horario, modalidad y correo o enlace HTTPS. Se puede editar, cerrar y reabrir una oferta propia.
3. Estudiante: abrir **Prácticas cercanas** → **Usar mi ubicación** (permiso solo bajo solicitud) o **Elegir zona en mapa** (sin permiso GPS). Elegir radio 5, 10, 25, 50 o 100 km. Las distancias son aproximadas en línea recta, no rutas de transporte.
4. El mapa **Prácticas cerca de mí** dibuja la zona elegida, el círculo del radio y un marcador por dirección, solo con las prácticas que están dentro del radio. Tocar un marcador muestra sus prácticas; si hay varias en la misma dirección, indica cuántas. Los filtros de texto y modalidad también se aplican al mapa.
5. Las prácticas remotas se incluyen opcionalmente y se ordenan después de las cercanas; no se les atribuye una distancia. Contacto por correo/enlace de la empresa, sin proceso formal de postulación.

## Datos y privacidad
- `companies/{uid}`: nombre, dirección, latitud/longitud y actualización. Solo su empresa propietaria puede escribir; lectura por propietario o administrador.
- `internships/{id}`: propietario, empresa, título, descripción, modalidad, estado, contacto, punto/dirección y actualización. Solo la empresa propietaria puede crear o editar. Los estudiantes solo leen las abiertas.
- La ubicación incluida en una oferta es pública para los usuarios autenticados que pueden verla. Cambiar la sede no mueve automáticamente ofertas ya publicadas.
- El origen del estudiante no se envía a Firestore. Se mantiene en memoria; solo se recuerda en Hive, por UID, si el estudiante marca **Recordar esta zona en este dispositivo**. El botón de quitar ubicación borra ese dato local.
- No se pide ubicación en segundo plano ni se guarda un historial. Android solicita solo ubicación aproximada mientras la persona usa la opción.
- El mapa consulta teselas públicas de OpenStreetMap y muestra atribución; necesita conexión. No se necesita clave de Google Maps. El proveedor del mapa recibe las solicitudes de las teselas mostradas.
- La caché conserva hasta 100 ofertas por cuenta para consulta sin conexión y muestra fecha/aviso de datos guardados. No garantiza que una oferta siga abierta: actualizar antes de contactar. Publicar/cerrar requiere conexión; las escrituras de ofertas usan transacciones y editar no reabre una oferta cerrada desde otro dispositivo.

## Arquitectura
Dominio tipado en `lib/features/internships/domain/`: Place, Internship, distancia Haversine, validación y ordenamiento. Datos en `data/`: repositorio Firestore/caché y geolocalización. Presentación: mapa, sede, editor y listado. Rutas protegidas para formularios `/company/*` y acceso a `/internships` desde navegación. Reglas validan roles, campos permitidos, estados, contacto, límites y coordenadas en el backend.

Se leen ofertas abiertas en páginas de 100 y se calcula proximidad en el cliente; no hay truncamiento silencioso del listado con conexión. Para catálogos masivos conviene indexación geográfica en backend. Esta versión está pensada para el MVP regional, no para un buscador mundial.

## Pruebas y evidencia
- Pruebas unitarias de distancia cero, simetría, antimeridiano, radio, orden, ofertas cerradas/remotas, coordenadas inválidas, serialización y privacidad local por UID.
- Pruebas de widget: una empresa publica con su ubicación precargada; un estudiante ve la oferta cercana y no la lejana en viewport móvil.
- Prueba Firebase en servidor aislado, proyecto `demo-llankay-hu11`, puerto 8180: propiedad, acceso sin sesión, oferta cerrada, modalidades, contactos, coordenadas inválidas y prohibición de campos extra. Solo usa datos sintéticos y limpia ese proyecto de emulación.
```sh
flutter analyze
flutter test --coverage
# Con Firestore Emulator en localhost:8180 y proyecto demo-llankay-hu11:
node --test test/firebase/internships.test.mjs
flutter build apk --debug
```
Para iniciar ese emulador independiente con el JAR ya descargado, usar Java 21+:
```sh
java -Duser.language=en -Duser.country=US -jar RUTA_AL_JAR_FIRESTORE --host 127.0.0.1 --port 8180 --project_id demo-llankay-hu11 --rules firestore.rules
```
La aplicación y el script de cuentas de demostración siguen usando el proyecto habitual `demo-llankay` y puertos 8080/9099/9199; no confundirlo con el servidor aislado de pruebas.

## Pendientes externos
Validar GPS/permisos/servicios desactivados en Android físico y render de teselas en redes reales. La ausencia de permiso permite elegir zona en mapa. Geolocalización web requiere HTTPS o localhost. iOS requiere revisión nativa y configurar `BYPASS_PERMISSION_LOCATION_ALWAYS=1` al construir para solicitar solo permiso durante uso; no se probó iOS en Windows. Firebase real/FCM/release y revisión lingüística de las historias previas siguen pendientes. No se importan ofertas de terceros ni se afirman vacantes reales a partir de los ejemplos del emulador.

## Resultado de validación de esta entrega
- `flutter analyze`: sin incidencias.
- `flutter test --coverage`: 22 pruebas aprobadas en total; 7 nuevas de HU11 (dominio/privacidad/rutas y flujos de empresa/estudiante).
- `node --test test/firebase/internships.test.mjs`: prueba de integración/reglas HU11 aprobada en el emulador aislado.
- `node --check functions/seed-emulator.mjs`: correcto.
- `flutter build apk --debug`: APK generado correctamente con la opción nueva. No es un release firmado para distribución.
- GPS físico, calidad real de teselas y plataformas Apple siguen pendientes; no se simularon como comprobados.

La revisión posterior de diseño/GPS y el buscador Photon se documentan en [DISENO-Y-UBICACION](DISENO-Y-UBICACION.md).
