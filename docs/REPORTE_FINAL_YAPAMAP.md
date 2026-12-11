# Reporte final YapaMap

## Corrección de cambio de usuarios

El catálogo público utiliza una única suscripción `snapshots()` a `restaurants` filtrada por `status == approved`. Ya no usa el UID del usuario. Las solicitudes propias utilizan `createdBy == uid`, y la suscripción de favoritos se cancela y reemplaza al cambiar de cuenta.

Los documentos aprobados son compartidos. Los pendientes solo son accesibles por propietario y administrador según las reglas.

## Funcionalidades implementadas

- Buscador por nombre, categoría, dirección y descripción.
- Filtro Todos/Favoritos.
- Catálogo y mapa compartidos mediante el mismo ViewModel.
- Marcadores con nombre visible y tarjeta informativa.
- Tema claro, oscuro y sistema persistido con SharedPreferences.
- ComboBox obligatorio de categorías normalizadas.
- Favoritos por usuario en Firestore.
- Valoraciones únicas por usuario en subcolecciones.
- Selección y vista previa de múltiples imágenes.
- Eliminación local de vistas previas antes de guardar.
- Galería en detalles.
- Panel administrativo con pestañas y Drawer.
- Notificaciones Firestore en tiempo real.
- Protección de panel y operaciones por rol administrador.

## Cloudinary

Se conserva el upload preset existente y se mantienen URLs públicas seguras y public_ids. La aplicación no almacena secretos.

## Configuración pendiente

- Desplegar las reglas revisadas después de validación.
- Asignar un administrador desde Firebase Console o Admin SDK.
- Configurar el preset unsigned.
- Ejecutar las pruebas manuales con cuentas reales o Emulator.
- Crear las funciones si se desea generar notificaciones desde backend; actualmente se crea una notificación desde el cliente al registrar la solicitud.
