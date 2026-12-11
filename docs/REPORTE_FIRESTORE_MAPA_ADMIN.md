# Reporte de Firestore, mapa y administrador

## Causa de la lectura anterior

La colección y la escritura coincidían: ambos usaban `restaurants`. Los principales problemas eran:

- Las listas dependían de consultas con `where` combinado con `orderBy`, lo que puede exigir índices compuestos.
- El modelo convertía cualquier documento sin `status` a `approved`, lo que podía desclasificar documentos antiguos.
- El mapa principal estaba configurado con una ubicación distinta y no mostraba marcadores desde el stream público.
- El panel administrativo mostraba datos, pero no incluía fotografía, ubicación ni información suficiente del registro.
- Las reglas no protegían completamente la corrección de campos durante aprobaciones o rechazos.

## Estructura real

Los restaurantes se guardan en la colección `restaurants`.

Campos utilizados:

- `name`
- `description`
- `category`
- `address`
- `location`: `GeoPoint`
- `latitude` y `longitude`: compatibilidad auxiliar
- `imageUrl`, `imageUrls`, `imagePublicIds`
- `createdBy`
- `status`: `pending`, `approved` o `rejected`
- `reviewedBy`
- `reviewedAt`
- `rejectionReason`
- `createdAt`
- `updatedAt`

## Correcciones realizadas

Se modificó el repositorio para:

- Escuchar aprobados mediante `status == approved` y clasificar en el cliente.
- Escuchar todas las solicitudes para administradores sin requerir índices adicionales.
- Escuchar las solicitudes propias por `createdBy`.
- Aprobar y rechazar con UID administrador y fecha de revisión.
- Permitir que una solicitud rechazada sea corregida y reenviada como `pending`.

El modelo:

- Lee `GeoPoint` como fuente geográfica principal.
- Mantiene `latitude` y `longitude` como respaldo para documentos antiguos.
- Acepta `createdAt` como Timestamp o texto ISO.
- Normaliza estados conocidos y conserva documentos antiguos sin `status` como `approved` para compatibilidad.

El mapa:

- Está centrado en Cochabamba.
- Renderiza únicamente restaurantes aprobados y con coordenadas válidas.
- Permite abrir una tarjeta informativa con fotografía, nombre, dirección, categoría y descripción.
- Incluye navegación a la vista de detalle.
- Se actualiza mediante `snapshots()`.

El panel administrativo:

- Tiene pestañas pendientes, aprobadas y rechazadas.
- Muestra fotografía, ubicación, UID del propietario y motivo de rechazo.
- Permite aprobar y rechazar registros.

## Reglas de seguridad

Las reglas permiten:

- Lectura de aprobados a usuarios autenticados.
- Lectura de propios o administración a propietarios/administradores.
- Registro de usuarios normales con rol `user`.
- Creación de solicitudes solamente por su propietario y con estado `pending`.
- Edición propia limitada a solicitudes no aprobadas y estado `pending`.
- Administración limitada a estados `approved` o `rejected`, conservando los datos principales del establecimiento.
- Registro administrativo mediante UID y fecha desde el cliente, protegido por el rol leído en `users/{uid}`.

No se desplegaron las reglas.

## Administrador

El rol no puede asignarse desde registro o perfil. Procedimiento:

1. Crear la cuenta en Firebase Authentication.
2. Abrir Firestore.
3. Ubicar `users/{uid}`.
4. Establecer `role: admin`.
5. Reiniciar/cerrar y volver a iniciar sesión en la aplicación.

El reemplazo por Firebase Admin SDK también es posible, pero requiere ejecutarlo fuera del cliente Flutter.

## Archivos modificados

- `lib/models/restaurant.dart`
- `lib/repositories/restaurant_repository.dart`
- `lib/viewmodels/restaurant_view_model.dart`
- `lib/views/map/map_view.dart`
- `lib/views/admin/admin_view.dart`
- `lib/views/restaurants/restaurant_form_view.dart`
- `lib/router/app_router.dart`
- `firestore.rules`
- `test/widget_test.dart`
- `docs/REPORTE_FIRESTORE_MAPA_ADMIN.md`

## Validación ejecutada

- `flutter pub get`: dependencias obtenidas.
- `dart format .`: ejecutado.
- `flutter analyze`: sin errores ni advertencias.
- `flutter test`: 2 pruebas pasaron.
- `flutter build apk --debug`: APK generado correctamente.

## Pendiente manual

No se ejecutaron pruebas reales contra Firebase durante esta sesión:

- Crear y asignar cuentas de prueba.
- Configurar o desplegar las reglas revisadas.
- Registrar establecimientos reales.
- Aprobar y rechazar desde una cuenta administrador.
- Verificar Cloudinary con credenciales/preset reales.
- Confirmar permisos `permission-denied` contra el proyecto conectado.
