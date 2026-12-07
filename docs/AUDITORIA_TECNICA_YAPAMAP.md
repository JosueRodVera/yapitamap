# Auditoría técnica de YapaMap

Fecha: 2026-12-07  
Alcance: inspección local, correcciones seguras y validación de Flutter, Android y Firestore. No se desplegaron reglas ni se escribieron datos en Firebase de producción.

## Resumen ejecutivo

**Estado general: CORREGIDO con bloqueos externos.** El análisis, las pruebas Flutter y la compilación Android debug terminan correctamente. Sin embargo, el identificador Android actual y el registrado en Firebase es `com.yapitamap.yapitamap`, mientras que el requisito de esta auditoría especifica `com.yapamap.yapamap`. No se cambió porque requiere registrar la aplicación con el identificador solicitado y obtener configuración Firebase coincidente. Tampoco se demostró una sesión real de autenticación ni se desplegaron las reglas. No hay dispositivo Android conectado.

## Estado por área

| Área | Estado | Evidencia y observaciones |
|---|---|---|
| Flutter y Dart | CORRECTO | Flutter 3.50.2 stable y Dart 3.14.2; SDK Flutter detectado en `C:\src\flutter`. `flutter`, `dart` y `code` están disponibles por PATH. |
| Android SDK | PENDIENTE | SDK detectado en `C:\Users\Usuariocc\AppData\Local\Android\sdk`. `flutter doctor -v` informa que falta `cmdline-tools` y no puede verificar el estado de licencias. La compilación instaló Android Platforms 34/36 y NDK 28.2, y Gradle aceptó las licencias requeridas para esas instalaciones. No existen variables `ANDROID_HOME`/`ANDROID_SDK_ROOT` en el proceso; Flutter detecta la ubicación predeterminada. |
| Java y Gradle | CORREGIDO | Java 26.0.1 y Gradle Wrapper 9.5.0. Kotlin incremental falló al cerrar sus cachés en Windows; se desactivó con `kotlin.incremental=false` en `android/gradle.properties`. El APK se compiló después. |
| Dispositivos | PENDIENTE | `flutter devices` solo encontró Windows, Chrome y Edge; no se encontró emulador o dispositivo Android. No se verificó ejecución en dispositivo. |
| VS Code | CORRECTO | El comando `code` está instalado. No existe configuración de workspace en `.vscode/`. Visual Studio no tiene componentes C++ requeridos para compilar el target Windows; no afecta el APK Android. |
| Dependencias | CORRECTO | `flutter pub get` terminó correctamente. Las dependencias bloqueadas son compatibles con el SDK; Pub informa versiones más nuevas fuera de las restricciones actuales, no un fallo de resolución. `firebase_core`, `firebase_auth`, `cloud_firestore`, `go_router`, `provider`, `flutter_map`, `latlong2` e `image_picker` están declaradas. |
| Firebase Android | BLOQUEADO | FlutterFire CLI 1.5.0 está instalado y los archivos locales corresponden al proyecto `yapitamap`, pero `applicationId`, `namespace`, `MainActivity`, `google-services.json` y el registro Firebase usan `com.yapitamap.yapitamap`, no el identificador requerido `com.yapamap.yapamap`. `main()` espera la inicialización, llama una sola vez a `WidgetsFlutterBinding.ensureInitialized()` y usa `DefaultFirebaseOptions.currentPlatform`. |
| Firebase para otras plataformas | PENDIENTE | Las opciones locales generadas solo contienen Android. El getter de opciones no está configurado para web, iOS, macOS, Windows o Linux. La app registrada en Firebase para Android, iOS y web aparece activa, pero no se amplió la configuración generada porque este avance está orientado a Android. |
| Authentication | PENDIENTE | Hay registro, inicio/cierre de sesión, validación de formularios, `authStateChanges`, persistencia proporcionada por Firebase Auth, manejo de errores y rutas protegidas. No se probó una sesión real. El proveedor Email/Password y sus credenciales deben confirmarse en Firebase Console. |
| Firestore | CORREGIDO / PENDIENTE | La CLI confirmó una base Firestore Native en `nam5`. El repositorio y modelo implementan CRUD y serialización de restaurantes. No hay alta de perfil `users/{uid}` ni repositorio/flujo de favoritos en la app; las reglas sí definen acceso seguro para ambas colecciones. No se ejecutaron lecturas o escrituras contra producción. |
| Reglas de seguridad | CORREGIDO localmente; PENDIENTE despliegue | `firestore.rules` exige autenticación para restaurantes, limita modificación/eliminación al creador y valida campos/coordenadas. Usuarios solo acceden a su UID. Favoritos validan identidad y propiedad en lectura, creación, actualización y eliminación, y exigen que exista el restaurante. La prueba local al emulador devolvió HTTP 403 para lectura anónima. No se consultaron ni desplegaron las reglas remotas. |
| MVVM | CORRECTO | Separación presente en `views/`, `viewmodels/`, `models/`, `repositories/`, `services/` y `router/`; `main.dart` se limita al arranque y composición de dependencias. |
| Navegación | CORREGIDO | `go_router` declara login, registro, establecimientos, mapa y detalle/edición. Se corrigió el guard para enviar a login mientras Firebase resuelve el estado inicial, evitando abrir una ruta privada antes de conocer la sesión. No se validó visualmente en dispositivo. |
| Mapa | CORRECTO | `flutter_map`, `latlong2`, teselas OpenStreetMap, marcadores con navegación y atribución visible están implementados. Los restaurantes vienen del stream Firestore y se filtran coordenadas fuera de rango. |
| Imágenes / Cloudinary | PENDIENTE | `image_picker` y carga unsigned a Cloudinary están preparados mediante `CLOUDINARY_CLOUD_NAME` y `CLOUDINARY_UPLOAD_PRESET`; no se encontró un API secret de Cloudinary en el código revisado. No se probaron credenciales ni carga real. |
| Secretos y archivos locales | CORREGIDO | Se eliminaron los marcadores de conflicto de `.gitignore` y se añadieron exclusiones para `android/local.properties`, `.env*` y llaves de firma. La configuración Firebase cliente local permanece sin seguimiento; contiene configuración de cliente, no una clave privada de cuenta de servicio. No se imprimieron sus valores en este informe. |
| Git/GitHub | CORRECTO con cambios locales | Remoto `origin` apunta a `JosueRodVera/yapitamap`. Rama actual `feature/mvp-complete`, con tres commits por delante de `main`; ambas ramas existen en remoto. No se detectaron conflictos sin resolver y `git diff --check` no encontró errores. Hay archivos locales modificados y configuraciones Firebase sin seguimiento; no se hizo commit, push ni PR. |

## Hallazgos y correcciones

1. **Marcadores de conflicto en `.gitignore`** — CORREGIDO. Se integraron las reglas de exclusión existentes, se eliminaron los marcadores y se añadieron exclusiones para archivos locales y de firma.
2. **Inicialización Firebase sin opciones explícitas** — CORREGIDO. `Firebase.initializeApp` recibe `DefaultFirebaseOptions.currentPlatform`.
3. **Ventana de acceso antes de resolver Auth** — CORREGIDO. Las rutas privadas redirigen a login durante la inicialización del estado de autenticación.
4. **Reglas Firestore ausentes** — CORREGIDO localmente. Se creó `firestore.rules` y se enlazó desde `firebase.json`. Las reglas se cargaron en el emulador y se verificó la denegación de lectura anónima.
5. **Cachés incrementales Kotlin en Windows** — CORREGIDO. La compilación inicial falló en el cierre de cachés de Kotlin; con incremental deshabilitado el build estándar de Flutter fue exitoso.
6. **SDK Android incompleto para `flutter doctor`** — PENDIENTE. Falta instalar Android SDK Command-line Tools y completar la verificación/aceptación interactiva de licencias.
7. **Cobertura parcial de Firebase** — PENDIENTE. No hay prueba real de signup/login ni operación autenticada en Firestore; tampoco se implementan perfiles de usuario o favoritos en la app.
8. **Configuraciones de Firebase multiplataforma** — PENDIENTE si se pretende ejecutar fuera de Android. `firebase_options.dart` solo contiene configuración Android.
9. **Identificador Android distinto al requisito** — BLOQUEADO. La app y configuración remota existente usan `com.yapitamap.yapitamap`; el requisito pide `com.yapamap.yapamap`. No se alteró localmente para evitar dejar `google-services.json` y Firebase Options incompatibles.

## Pruebas y compilación

| Comando / comprobación | Resultado |
|---|---|
| `flutter --version` | CORRECTO — Flutter 3.50.2 |
| `dart --version` | CORRECTO — Dart 3.14.2 |
| `flutter doctor -v` | PENDIENTE — Android Command-line Tools/licencias; componentes C++ de Windows |
| `flutter devices` | CORRECTO — detectó Windows, Chrome y Edge; sin Android |
| `flutter pub get` | CORRECTO |
| `dart format .` | CORRECTO — 18 archivos inspeccionados; 0 cambios de formato |
| `flutter analyze` | CORRECTO — no issues found |
| `flutter test` | CORRECTO — 2 pruebas aprobadas |
| Emulador Firestore local | CORRECTO — emulador inicia con las reglas y lectura anónima responde 403 |
| Firestore de producción | NO VERIFICADO — se confirmó la base existente con una consulta de solo lectura; no se hicieron escrituras |
| `flutter build apk --debug` | CORRECTO — APK generado en `build/app/outputs/flutter-apk/app-debug.apk` |

La compilación reportó avisos no bloqueantes de compatibilidad de opciones Java 8 y una API deprecada en `geolocator_android`/Firestore. No quedaron errores de análisis, pruebas o compilación.

## Acciones externas necesarias

1. Instalar **Android SDK Command-line Tools (latest)** desde Android Studio > SDK Manager > SDK Tools y ejecutar `flutter doctor --android-licenses` desde una terminal interactiva. Después, volver a ejecutar `flutter doctor -v`.
2. En Firebase Console del proyecto `yapitamap`, verificar que Email/Password está habilitado. Probar registro e inicio de sesión con una cuenta de desarrollo.
3. En el proyecto Firebase `yapitamap`, registrar una app Android con package `com.yapamap.yapamap`; luego obtener su `google-services.json` y regenerar las opciones Android con `flutterfire configure --project yapitamap --platforms android`. Actualizar `applicationId`, `namespace` y el package de `MainActivity` al mismo identificador antes de compilar de nuevo.
4. Revisar y desplegar las reglas solo cuando se confirme el proyecto destino: `firebase deploy --only firestore:rules --project yapitamap`. La auditoría no desplegó cambios a producción.
5. Para ejecutar Firebase en web/iOS, regenerar opciones con FlutterFire para las plataformas necesarias y volver a compilar.
6. Si el alcance de la tarea incluye favoritos y perfil, completar sus modelos/repositorios y UI; las reglas ya contemplan el acceso de esos documentos.
7. Conectar un emulador o dispositivo Android para verificar los flujos de UI y servicios externos en ejecución.

## Estrategia Git para la Tarea 2

- Mantener el trabajo en `feature/mvp-complete` y abrir un Pull Request hacia `main` después de revisar los cambios locales.
- Separar cambios por bloques coherentes (configuración Firebase/reglas, autenticación/navegación y funcionalidad de restaurantes/mapa).
- No incluir credenciales privadas ni artefactos de build; revisar las configuraciones Firebase locales antes de agregarlas al PR.
- No se creó PR ni se modificaron ramas remotas durante esta auditoría.
