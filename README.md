# YapaMap

YapaMap es una aplicación móvil Flutter para descubrir y registrar establecimientos gastronómicos en un mapa.

## Objetivo del MVP

Completar el flujo principal: registro e inicio de sesión, consulta de establecimientos, creación y edición de datos reales en Firestore, visualización geográfica y consulta de detalles.

## Tecnologías

- Flutter y Dart
- Firebase Authentication
- Cloud Firestore
- Provider (MVVM)
- go_router
- flutter_map con OpenStreetMap
- Geolocator e image_picker
- Cloudinary mediante unsigned upload preset opcional
- Material 3

## Arquitectura

El proyecto usa MVVM:

- `lib/models`: entidades del dominio.
- `lib/repositories`: acceso a Firebase y persistencia.
- `lib/services`: servicios externos como Cloudinary.
- `lib/viewmodels`: estado reactivo y casos de uso.
- `lib/views`: pantallas y widgets.
- `lib/router`: navegación privada y pública con go_router.

## Configuración de Firebase

1. Crea o selecciona un proyecto de Firebase.
2. Habilita Authentication y el proveedor Email/Password.
3. Crea una base Cloud Firestore.
4. El identificador objetivo para Android es `com.yapamap.yapamap`. La configuración local actual aún usa `com.yapitamap.yapitamap`; registra la app objetivo en Firebase y descarga una configuración compatible antes de cambiar el identificador local o publicar.
5. Descarga `google-services.json` y colócalo en `android/app/google-services.json`.
6. Revisa las reglas en `firestore.rules`; estas permiten lectura a usuarios autenticados y limitan cambios de establecimientos a su creador. No uses reglas públicas. Para desplegarlas, valida primero el proyecto y luego ejecuta `firebase deploy --only firestore:rules`.
7. Reinicia la aplicación.

La colección `restaurants` usa: `name`, `description`, `category`, `address`, `latitude`, `longitude`, `imageUrl`, `createdBy` y `createdAt`.

## Cloudinary

No hay secretos de Cloudinary almacenados en el cliente. Para habilitar fotografías:

```powershell
flutter run --dart-define=CLOUDINARY_CLOUD_NAME=TU_CLOUD_NAME --dart-define=CLOUDINARY_UPLOAD_PRESET=TU_UNSIGNED_PRESET
```

El preset debe ser unsigned y debe permitir la carpeta `yapitamap/restaurants`.

## Instalación y ejecución

Requisitos: Flutter SDK, Android SDK y Firebase configurado.

```powershell
flutter pub get
flutter run
```

Comandos de calidad:

```powershell
dart format .
flutter analyze
flutter test
flutter build apk --debug
```

## Funcionalidades

- Registro e inicio de sesión con correo y contraseña.
- Persistencia de sesión proporcionada por Firebase Authentication.
- Protección de rutas privadas.
- Alta, consulta, edición y eliminación de establecimientos.
- Validación de formularios y coordenadas.
- Listado dinámico mediante snapshots de Firestore.
- Mapa OpenStreetMap con marcadores y atribución visible.
- Geolocalización opcional del dispositivo.
- Integración preparada para fotografías mediante Cloudinary.
- Estados de carga, error, vacío y éxito.

## Evidencias

Las evidencias verificables se registrarán en `docs/evidencias/` sin inventar capturas ni resultados no ejecutados.
