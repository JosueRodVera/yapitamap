# Resumen técnico

## Cambios realizados

- Se reemplazó la plantilla de contador por YapaMap.
- Se añadió una arquitectura MVVM con modelos, repositorios, servicios, view models y vistas.
- Se integró Firebase Authentication y Firestore.
- Se añadió navegación protegida con go_router.
- Se implementaron registro, inicio de sesión, cierre de sesión y persistencia de sesión.
- Se implementaron CRUD de establecimientos y snapshot dinámico.
- Se añadió mapa con flutter_map, marcadores OpenStreetMap y atribución.
- Se preparó carga de fotografías a Cloudinary mediante configuración sin secretos.
- Se añadieron permisos Android de internet y ubicación.
- Se actualizó la documentación y se sustituyó la prueba de contador por pruebas de modelo y configuración.

## Funcionalidades terminadas

- Navegación principal.
- Validación de autenticación y formularios.
- Vistas de carga, error y vacío.
- Registro y edición de establecimientos.
- Eliminación restringida al creador.
- Marcadores geográficos.

## Pendientes externos

- Configuración real de Firebase Android.
- Reglas Firestore para usuarios autenticados.
- Credenciales públicas permitidas de Cloudinary.
- Ejecución y evidencias en un dispositivo/emulador.
- Creación de PR y actualización de Trello si existe acceso.
