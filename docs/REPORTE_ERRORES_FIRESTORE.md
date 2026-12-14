# Auditoría de errores Firestore y categoría

## Alcance del diagnóstico

Se contrastaron las llamadas reales del cliente con `firestore.rules`. No hay Firebase Emulator configurado en `firebase.json` y no está disponible el comando `firebase` en el entorno. Por ello, la comparación de reglas describe el archivo local; no es posible inspeccionar o certificar qué versión está desplegada en el proyecto remoto.

## Alta de establecimiento

**Operación y ruta:** `RestaurantRepository.createRestaurant()` hace `add()` sobre `restaurants/{autoId}`.

**Payload generado:** `Restaurant.toFirestore()` incluye `name`, `description`, `category` (String), `address`, `location` (GeoPoint), `latitude`, `longitude`, `imageUrl`, `imageUrls`, `imagePublicIds`, `createdBy`, `status`, `createdAt` y `updatedAt`. El repositorio fuerza `status: pending` y agrega campos de revisión nulos. Las imágenes son URLs y public IDs, no Base64.

**Regla local:** exige sesión, `createdBy == request.auth.uid`, estado pending, campos de texto String y ubicación GeoPoint (`latlng`) o coordenadas numéricas. El formulario envía el UID de `AuthViewModel.user`; el ViewModel lo compara con el UID de sesión antes de escribir. El payload satisface las condiciones visibles de la regla local.

Después de crear el documento, el cliente intenta una segunda escritura en `notifications/{autoId}`. Si esa segunda operación es denegada por reglas desplegadas antiguas o distintas, el documento del establecimiento ya se habrá guardado. Se cambió el flujo para comunicar el fallo de notificación por separado, sin informar falsamente que falló el alta ni inducir un reintento duplicado. La regla local de notificaciones también exige propietario y estado pendiente del restaurante.

**Conclusión:** no se encontró una condición de la regla local de alta que rechace el payload actual. Si falla la escritura principal en el dispositivo, la causa concreta dependerá de la regla desplegada y del UID/token en ese momento; no se puede atribuir honestamente a una condición remota sin emulador o logs de Firebase.

Como el alta y la notificación son dos escrituras independientes, un error del segundo paso podía mostrarse como si hubiera fallado el registro, aunque `restaurants/{id}` ya existiera. Ese falso fallo está corregido: se informa el problema de notificación por separado.

## Puntuaciones

**Ruta:** `restaurants/{restaurantId}/ratings/{uid}`. El ID de documento es el UID autenticado; el valor se envía como entero de 1 a 5 y tiene `createdAt`/`updatedAt`.

La regla permite crear/actualizar solo el documento del mismo UID, solo si el restaurante está aprobado y con valor entre 1 y 5. Las actualizaciones preservan `createdAt`; el repositorio ahora usa transacción y escribe `createdAt` solo en la creación. Se mantiene una sola valoración activa por usuario y restaurante.

La vista-modelo también valida UID de sesión, límites y resultados tardíos. Un rechazo `permission-denied` se comunica explícitamente.

## Favoritos

**Ruta:** `favorites/{uid}_{restaurantId}`. Payload: `userId`, `restaurantId`, `createdAt`.

**Causas encontradas en código/reglas:**

- La comprobación de favorito hacía `snapshots()` directamente sobre un documento que no existe aún. La regla de lectura dependía de `resource.data.userId`; en un documento inexistente no hay propietario que pueda satisfacerla.
- `set()` sobre un ID ya existente es una actualización. La regla local negaba todas las actualizaciones (`allow update: if false`), incluso si el documento era del mismo usuario.

Se cambió el stream de estado a consulta filtrada por `userId` y `restaurantId`, se permitió actualización solo al mismo propietario manteniendo ambos IDs, y se conservaron lecturas y borrados limitados al propietario. La creación exige autenticación y existencia del restaurante.

## Perfil y rol

El perfil vive en `users/{uid}`. El acceso de lectura/escritura del perfil es del propio UID, y los administradores se identifican leyendo `role` en el perfil. El rol normal no se promueve desde el cliente. Los permisos no asumen que un usuario autenticado sea administrador.

## ComboBox

Las categorías se mantienen como Strings normalizados de una lista fija. Se habilitó expansión del campo, altura máxima de menú y texto con ajuste/ellipsis para prevenir el desbordamiento de la categoría larga.

## Validación

- `flutter analyze` y `flutter test` deben ejecutarse después de los cambios.
- La prueba automatizada cubre serialización de GeoPoint y rechazo de puntuaciones fuera de rango.
- Resultado ejecutado: `flutter analyze` sin issues; `flutter test` pasó 5 pruebas.
- No se ejecutaron escrituras contra Firebase real o Emulator; por tanto, no se declara que las tres operaciones ya hayan pasado en el backend remoto.
- La raíz común probable de denegaciones en el servidor es que Firebase tenga reglas distintas/desactualizadas respecto a este archivo local. No se pudo verificar ni desplegar esa configuración: el entorno no tiene Firebase CLI ni Emulator configurado.
- Las reglas locales deben publicarse con el procedimiento aprobado del proyecto y probarse en Emulator o con dos cuentas de prueba.
