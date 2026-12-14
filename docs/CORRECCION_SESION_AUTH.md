# Corrección de cambio de sesión

## Causa encontrada

El `RestaurantViewModel` se mantenía durante toda la vida de la aplicación y abría sus streams una sola vez en el constructor. Las solicitudes propias se inicializaban con `??=`, por lo que podían quedar ligadas al primer UID. Además, el callback asíncrono de `authStateChanges` esperaba cargar perfil y rol antes de emitir al ViewModel, y la lectura del rol terminaba sin una protección contra resultados tardíos. Un resultado de rol de A podía llegar después del inicio de B.

Los streams cancelados tampoco limpiaban por sí solos las listas ya cargadas del ViewModel.

## Cambios realizados

- `AuthRepository.authStateChanges` ahora reenvía directamente los eventos de Firebase Authentication. Un error de lectura del perfil ya no interrumpe la emisión del evento de autenticación.
- El ViewModel de autenticación aplica una revisión creciente de sesión. El usuario y rol se reinician al cambiar UID, y las consultas de rol comprueban UID/revisión antes de actualizar la interfaz.
- El rol falla de forma restrictiva a `user`; los errores de perfil se comunican en el estado de autenticación.
- El `RestaurantViewModel` observa centralmente el `AuthViewModel`.
- Al cambiar UID cancela las suscripciones anteriores, limpia datos privados y vuelve a suscribirse a catálogo, solicitudes propias y favoritos.
- Las respuestas de streams comprueban UID y revisión. Las cargas administrativas se crean solo cuando el rol actual es admin y se eliminan al perder ese rol.
- La consulta individual de restaurante ignora resultados que terminan después de un cambio de sesión.
- Los errores `permission-denied` y `unauthenticated` del catálogo se presentan como error, no como lista vacía.
- El catálogo de restaurantes aprobados sigue siendo compartido: filtra por estado, no por UID.

## Archivos

- `lib/repositories/auth_repository.dart`
- `lib/viewmodels/auth_view_model.dart`
- `lib/viewmodels/restaurant_view_model.dart`
- `lib/main.dart`
- `lib/views/restaurants/restaurant_list_view.dart`
- `lib/views/admin/admin_view.dart`
- `test/auth_session_test.dart`

## Verificación

- `flutter analyze`: sin issues.
- `flutter test`: 4 pruebas pasaron.
- Se añadieron pruebas unitarias para logout/login entre cuentas, resultado de rol tardío y limpieza/recreación de streams y datos privados.
- No se ejecutó una prueba en un teléfono conectado a Firebase; se debe validar con dos cuentas reales o con Firebase Emulator.

## Prueba manual recomendada

1. Inicia sesión con A y comprueba su rol, solicitudes propias y favoritos.
2. Cierra sesión; confirma que el catálogo privado/favoritos de A se limpian antes de iniciar otra cuenta.
3. Inicia sesión con B sin cerrar la app; comprueba que aparecen solicitudes/favoritos de B y que los aprobados siguen visibles.
4. Vuelve a cerrar sesión y entra de nuevo con A.
5. Repite el ciclo varias veces y verifica usuario, rol y datos propios.
6. Prueba con un admin y con un usuario normal; confirma que el panel queda inaccesible para el segundo.
