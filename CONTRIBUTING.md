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
