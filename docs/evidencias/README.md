# Evidencias y estado de pruebas

Este directorio conserva artefactos reales generados durante la implementación.

## Pendiente externo

- `android/app/google-services.json` no existe en el repositorio.
- No se pudo comprobar un flujo Firebase real sin credenciales Android.
- No se pudo ejecutar Flutter en el entorno actual porque el SDK no está disponible en el PATH ni se encontró en las rutas comunes.
- Los valores de Cloudinary no están definidos; se dejó una integración segura mediante `--dart-define`.

## Evidencias previstas

- Salida de `flutter pub get`
- Salida de `dart format .`
- Resultado de `flutter analyze`
- Resultado de `flutter test`
- APK generado por `flutter build apk --debug`
- Capturas del registro, listado, mapa y detalle

## Evidencias verificadas

- `flutter pub get`: completado correctamente.
- `dart format lib test`: completado correctamente.
- `flutter analyze`: resultado `No issues found!`.
- `flutter test`: 2 pruebas ejecutadas y aprobadas.
- `flutter build apk --debug --no-pub`: intentado dos veces. El primer intento quedó bloqueado por memoria con `-Xmx8G`; se ajustó a `-Xmx1536m`. El segundo intentó compilar en Gradle y terminó con `Gradle build daemon disappeared unexpectedly`; el equipo dispone de 4 GB de RAM y no se obtuvo APK.
