# Estructura Firestore de YapaMap

## Colecciones

### restaurants

- `name`, `description`, `category`, `address`
- `location`: `GeoPoint`
- `latitude`, `longitude`: compatibilidad
- `imageUrl`, `imageUrls`, `imagePublicIds`
- `createdBy`
- `status`: `pending`, `approved`, `rejected`
- `reviewedBy`, `reviewedAt`, `rejectionReason`
- `createdAt`, `updatedAt`

Subcolección `restaurants/{id}/ratings/{uid}`:

- `rating`: entero de 1 a 5
- `createdAt`, `updatedAt`

### users

Documentos `users/{uid}`:

- `uid`, `name`, `email`
- `role`: `user` o `admin`
- `createdAt`, `updatedAt`

### favorites

Documentos identificados como `${uid}_${restaurantId}`:

- `userId`
- `restaurantId`
- `createdAt`

### notifications

- `type`
- `restaurantId`
- `restaurantName`
- `requesterUid`
- `read`
- `createdAt`

## Seguridad

Las reglas permiten lectura pública autenticada solo de aprobados, lectura propia y administrativa del resto, creación propia de solicitudes, actualización administrativa protegida por el rol leído en `users/{uid}` y valoraciones individuales por usuario.
