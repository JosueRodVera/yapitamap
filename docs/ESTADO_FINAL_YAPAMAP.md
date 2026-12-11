# Estado final de YapaMap

## Funcionalidades implementadas

- Selector de ubicación OpenStreetMap centrado inicialmente en Cochabamba.
- Selección por toque del mapa y confirmación de coordenadas.
- Obtención de la ubicación GPS actual, solicitud de permisos y manejo de permisos denegados.
- Separación entre ubicación GPS temporal y ubicación confirmada del establecimiento.
- Guardado principal de ubicación como `GeoPoint`, con latitud y longitud auxiliares por compatibilidad.
- Panel básico de administración con solicitudes pendientes, aprobadas y rechazadas.
- Acciones de aprobar y rechazar; el rechazo exige un motivo.
- Detección del rol `admin` mediante el documento `users/{uid}`.
- Identidad azul/verde/amarilla aplicada al tema central.
- Integración Cloudinary existente mantenida: límite de 5 MB, formatos permitidos y persistencia de URL/public_id.

## Configuración manual pendiente

- Asignar un administrador únicamente desde Firebase Console o Firebase Admin SDK:
  1. Crear o seleccionar la cuenta en Firebase Authentication.
  2. Abrir Firestore y el documento `users/{uid}` correspondiente.
  3. Establecer `role` como `admin`.
- No asignar roles desde el cliente Flutter.
- Configurar el preset unsigned `yapitamap_unsigned` con acceso a `yapitamap/restaurants`.
- Desplegar las reglas de Firestore existentes después de revisar el entorno y contar con autorización.
- Crear cuentas de prueba manualmente o mediante el Firebase Authentication Emulator si no existen.

## Validación ejecutada

- `dart format lib test`: completado.
- `flutter analyze`: sin errores ni advertencias.
- `flutter test`: 2 pruebas pasaron.
- `flutter build apk --debug`: iniciado y detenido después de una ejecución prolongada durante la preparación/compilación de Android; no se obtuvo APK confirmado.
