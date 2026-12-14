# Reporte final YapaMap

## Corrección de cambio de usuarios

El catálogo público utiliza una suscripción `snapshots()` a `restaurants` filtrada por `status == approved`. Ya no usa el UID del usuario. Las solicitudes propias utilizan `createdBy == uid`. Al cambiar de UID, el ViewModel cancela las suscripciones anteriores, limpia estado privado y vuelve a crear streams para el UID nuevo. Los resultados tardíos se ignoran mediante una revisión de sesión. Detalle en [CORRECCION_SESION_AUTH.md](./CORRECCION_SESION_AUTH.md).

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

## Validación de cambio de sesión

- Pruebas unitarias de cambio de A → logout → B → logout → A y rol tardío añadidas y ejecutadas.
- `flutter analyze`: sin issues.
- `flutter test`: 4 pruebas pasaron.
- Pendiente la prueba real en teléfono o Firebase Emulator.
