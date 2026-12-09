# Pruebas de integración

## Ejecutadas
- `dart format lib test`: completado.
- `flutter analyze`: completado sin problemas.
- `flutter test`: 2 pruebas, todas aprobadas.
- `flutter build apk --debug`: APK generado en `build/app/outputs/flutter-apk/app-debug.apk`.

## Pendientes manuales
- Desplegar `firestore.rules` a Firebase.
- Crear o verificar los documentos `users/{uid}` de las dos cuentas existentes.
- Asignar administrador únicamente desde Firebase Admin SDK o backend confiable.
- Verificar Cloudinary realizando una subida real desde Android.
- Verificar registro, login y consulta con dos cuentas reales.
- Crear aprobaciones y rechazos desde el entorno administrativo.
