# Contribuir

```sh
git fetch origin
git checkout develop
git pull --ff-only origin develop
git checkout -b feature/HU01-autenticacion
flutter pub get
flutter analyze
flutter test
```

Separar presentación/dominio/datos, reutilizar componentes y no tocar datos de otro usuario. Añadir pruebas por criterio. Usar Conventional Commits, subir la rama y abrir PR hacia develop con resultados reales y pendientes. Esperar revisión antes de fusionar. Nunca force push ni secretos. Crear las siguientes ramas de historia solo cuando empiece su implementación, después de revisar sus dependencias.

## Codificación de los textos
Guardar el código y los textos en **UTF-8**. No convertirlos a ANSI/Windows-1252 ni reemplazar tildes o la ñ con signos de interrogación. La configuración del editor y la prueba `test/unit/text_encoding_test.dart` detectan regresiones. En scripts de PowerShell/Python, usar entrada y salida UTF-8 explícitas al escribir archivos con caracteres españoles.

La configuración de Firebase real queda a cargo del compañero responsable del backend; las correcciones de texto no requieren modificar credenciales, reglas ni servicios.
