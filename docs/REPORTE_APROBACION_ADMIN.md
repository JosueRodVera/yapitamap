# Reporte: aprobación de restaurantes y notificaciones

## Diagnóstico

El alta y la notificación son dos escrituras independientes:

1. `RestaurantRepository.createRestaurant()` crea `restaurants/{id}` con `createdBy` del usuario y `status: pending`.
2. Solo después, `RestaurantViewModel.create()` intenta crear un documento en `notifications/{autoId}`.

El aviso “Establecimiento registrado; Firestore denegó esta operación” se genera en el `catch` de la segunda escritura. Por tanto, si se muestra ese aviso, el alta del restaurante ya fue confirmada y el permiso denegado corresponde a la creación de la notificación, no a la creación del restaurante. La notificación es secundaria y su fallo no convierte el alta en fallida.

La regla local de `notifications` permite crearla únicamente al propietario autenticado de un restaurante que existe y aún está `pending`, con `requesterUid` igual al UID de sesión. El repositorio envía esos campos. Si la regla local y los datos reales coinciden, un `permission-denied` en esta operación apunta a reglas distintas/publicadas desactualizadas o a discrepancia en los datos de sesión/documento. No se pudo comprobar cuál aplica en el backend remoto.

La consulta administrativa usa `restaurants` completo (`watchAllRestaurants()`), sin filtrar por `createdBy`; el panel filtra por estado en memoria. La rama administrativa local de `allow update` no compara al admin con el creador: exige `isAdmin()`, restaurante `pending`, `reviewedBy` igual al UID autenticado y solo permite cambiar `status`, `reviewedBy`, `reviewedAt` y `rejectionReason`. Así, esa rama permite revisar solicitudes de cualquier propietario. La rama de propietario es independiente y no permite aprobar ni rechazar.

No es posible afirmar que el error reportado para restaurantes ajenos tenga una causa remota exacta: el estado de las reglas desplegadas y el contenido de `users/{UID_REAL}` no son accesibles desde este entorno. Si el código local ya está actualizado, causas pendientes de verificación incluyen reglas remotas antiguas o un rol/UID real distinto del esperado. No se cambió ningún rol.

## Cambios locales

- `firestore.rules`: la autorización admin se basa en `users/{uid}.role == 'admin'`, permite revisar cualquier restaurante pendiente y limita los campos administrativos. La regla de perfil impide que el usuario cambie su propio rol.
- `lib/repositories/restaurant_repository.dart`: la aprobación/rechazo actualiza únicamente estado, UID revisor, marca temporal del servidor y motivo. El stream administrativo consulta todos los restaurantes.
- `lib/viewmodels/restaurant_view_model.dart`: mantiene el fallo de notificación separado del resultado del alta y ahora identifica `notifications/{id}` en el aviso de `permission-denied`. Los errores de aprobación/rechazo tienen estado propio; los resultados tardíos de sesión se siguen descartando.
- `lib/views/admin/admin_view.dart`: presenta el resultado de aprobar/rechazar mediante SnackBar y muestra el error del stream administrativo en lugar de presentarlo como una lista vacía.

## Verificación de rol y despliegue

`AuthRepository` y las reglas consultan el documento `users/{uid}` usando el UID autenticado y comparan exactamente `role: admin`. La cuenta autorizada debe tener ese documento asignado manualmente por un operador confiable en Firebase Console o Admin SDK. No asignes el rol desde la aplicación cliente ni compartas credenciales privilegiadas.

Las reglas de este repositorio son locales; no se desplegaron ni se verificaron contra el proyecto `yapitamap`. Con Firebase CLI instalado y autenticado con una cuenta autorizada, publica con:

```powershell
firebase deploy --only firestore:rules --project yapitamap
```

Confirma en Firebase Console que el proyecto seleccionado es `yapitamap` y que `users/{UID_REAL_DEL_ADMIN}.role` vale exactamente `admin`. No basta con que una pantalla cliente muestre el rol.

## Pruebas y limitaciones

- `dart format .`: correcto.
- `flutter analyze`: sin issues.
- `flutter test`: 7 pruebas pasaron.
- `npm run test:firestore-rules`: 4 pruebas pasaron en Firebase Emulator con los contextos `user-a` y `admin`. Se confirmó lectura administrativa de solicitudes ajenas, aprobación y rechazo, revisión de una solicitud propia, denegación de aprobación por usuarios normales, protección de `createdBy` y `users/{uid}.role`, y escritura de notificaciones limitada al propietario.
- Los mensajes `PERMISSION_DENIED` del emulador son de las aserciones negativas esperadas; no falló ninguna operación autorizada.
- `npm audit`: 0 avisos en las dependencias del proyecto. Firebase CLI 15.39.0 se necesita externamente para ejecutar el emulador y no se añade como dependencia de la aplicación.
- No se probaron cuentas reales ni se hicieron escrituras contra Firestore de producción. Firebase CLI no está autenticado en este entorno, por lo que no se pudo inspeccionar ni publicar el estado remoto de reglas.
- Para publicar las reglas locales en el proyecto correcto, autentícate con una cuenta autorizada y ejecuta `firebase deploy --only firestore:rules --project yapitamap`. Después, verifica con dos cuentas reales y revisa los registros de producción.
