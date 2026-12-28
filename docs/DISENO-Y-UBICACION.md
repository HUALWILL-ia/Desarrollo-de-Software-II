# Diseño y ubicación — nueva revisión

## Cambios
- Tema burdeos coherente en modo claro/oscuro: superficies suaves, campos amplios, tarjetas redondeadas y botones accesibles.
- Navegación inferior con etiquetas y selección de pantalla actual, en lugar de iconos sin contexto.
- Cabeceras informativas en talento y prácticas; tarjetas con contenidos derivados de los datos existentes, no contadores ficticios.
- Guía de portafolio con progreso calculado y recomendaciones opcionales (incluido GitHub, que no se convierte en requisito).
- Búsqueda local de ofertas por empresa, título y descripción, combinando palabras y sin exigir acentos; filtros de modalidad y contador real de resultados.
- Selector de ubicación a pantalla completa con búsqueda de direcciones, resultados, marcador, GPS y confirmación explícita.
- La dirección seleccionada se incorpora al formulario de empresa si estaba vacío; no se pierde el texto que ya escribió la persona.

## Ubicación: diagnóstico y corrección
Antes solo se declaraba permiso aproximado y se esperaba una ubicación de precisión media por un tiempo corto. En Android y en emuladores sin proveedor de red, eso podía impedir recibir una posición GPS.

Ahora se declaran COARSE y FINE, se pide permiso solo al tocar GPS y se utiliza LocationManager en Android para una lectura de alta precisión. La persona conserva la elección de permisos del sistema; no se solicita ubicación en segundo plano. Si no hay señal en 25 segundos, solo se admite una última posición de menos de dos minutos; nunca se inventa un punto ni se cambia a Cusco como si fuese la ubicación real.

Se distinguen GPS apagado, permiso denegado/bloqueado, tiempo agotado y error de proveedor. Hay accesos a ajustes y alternativa por búsqueda o punto manual. Si un navegador no puede abrir ajustes, se informa cómo hacerlo manualmente.

En el emulador Android hay que enviar una posición: Extended controls → Location → Set location, o `adb emu geo fix LONGITUD LATITUD`. Permitir GPS no crea por sí solo una señal de prueba.

## APIs y privacidad
Se mantiene **OpenStreetMap** para las teselas y su atribución. Se incorpora [Photon](https://github.com/komoot/photon), basado en datos de OpenStreetMap, para búsquedas explícitas de direcciones. No se utiliza Google Maps ni se requieren claves.

El servidor público de demostración de Photon solo es apropiado para búsquedas muy ocasionales, sin garantía de disponibilidad. La interfaz no hace autocompletado ni consultas periódicas: solo consulta al enviar la búsqueda. Hay timeout, caché de 30 búsquedas y protección contra peticiones simultáneas o repetidas en menos de un segundo. Para uso sostenido, configurar una instancia propia o proveedor con capacidad acordada:

```sh
flutter run --dart-define=PHOTON_BASE_URL=https://TU_INSTANCIA_PHOTON
```

Solo se envía el texto que la persona busca (sin adjuntar su GPS); se usa un sesgo de referencia hacia Cusco, no una restricción geográfica. No introducir información confidencial en la búsqueda. Las teselas del mapa se solicitan a OpenStreetMap conforme a la zona mostrada. El origen del estudiante sigue sin enviarse a Firestore y solo se recuerda localmente si lo elige.

## Pruebas reproducibles
```sh
flutter analyze
flutter test --coverage
# Prueba de dispositivo Android con permisos ya concedidos y señal de prueba en Cusco:
adb shell pm grant pe.edu.unsaac.llankay android.permission.ACCESS_FINE_LOCATION
adb shell pm grant pe.edu.unsaac.llankay android.permission.ACCESS_COARSE_LOCATION
adb emu geo fix -71.9675 -13.5319
flutter test integration_test/location_device_test.dart -d emulator-5554 --timeout 2m
```

La prueba de integración usa coordenadas sintéticas inyectadas en el emulador y una búsqueda pública de Cusco. No debe ejecutarse sobre un teléfono con ubicación real esperando esas coordenadas. Las pruebas unitarias verifican permisos, fallos, caché GPS caducada, formato GeoJSON longitud/latitud, respuesta 429, caché de búsquedas y filtros de texto.

La validación en un emulador no sustituye pruebas físicas de GPS, precisión aproximada, redes lentas, accesibilidad y plataformas Apple. Firebase real, FCM y firma release siguen fuera de esta revisión.

## Red de desarrollo con inspección HTTPS
La prueba Android detectó `CERTIFICATE_VERIFY_FAILED`: Avast Web/Mail Shield de este equipo presentaba una raíz que Windows ya consideraba confiable, pero Android no conocía. No se desactivó la validación TLS ni se añadió el certificado al repositorio, al almacén global Android o al APK de producción.

Se añadió una opción explícita de depuración: `DEV_CA_FILE`, que solo se acepta en modo debug y dentro de los archivos privados de la app. Cuando se configura, se añade esa CA local al contexto TLS manteniendo la comprobación de firma/cadena y nombre del servidor. En release y profile esta opción no se aplica. Por defecto no se carga ninguna CA adicional. El fichero debe proceder de una cadena que el equipo haya validado, no de una descarga arbitraria.

Para esta prueba se exportó temporalmente la raíz pública de la cadena HTTPS validada por Windows, se copió a los archivos privados de la app del emulador con `adb run-as` y se ejecutó:
```sh
flutter test integration_test/location_device_test.dart -d emulator-5554 --timeout 2m --dart-define=DEV_CA_FILE=/data/user/0/pe.edu.unsaac.llankay/files/preview-root.pem
```
El runner elimina la app después de las pruebas, por lo que la configuración de certificado/permisos debe prepararse al instalar el APK de pruebas (el setup espera hasta 30 segundos por el fichero). En una red sin inspección HTTPS no se necesita esta opción.

## Resultados de esta revisión
- `flutter analyze`: sin incidencias en la revisión validada.
- `flutter test --coverage`: 28 pruebas aprobadas.
- Integración en Android: las 2 pruebas de GPS y búsqueda real de Cusco aprobadas, con la CA local de desarrollo descrita arriba.
- Consulta HTTPS desde Windows a Photon: correcta; parser, caché y fallos HTTP se prueban también sin depender de la red.
- Las pruebas usan coordenadas sintéticas, no la ubicación personal del usuario.
