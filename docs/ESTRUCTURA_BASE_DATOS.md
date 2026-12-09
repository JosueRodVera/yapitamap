# Estructura de datos

## users/{uid}
- uid
- name
- email
- role: `user` o `admin`
- createdAt
- updatedAt

## restaurants/{restaurantId}
- name
- description
- category
- address
- location: GeoPoint
- latitude: compatibilidad
- longitude: compatibilidad
- imageUrl
- imageUrls
- imagePublicIds
- createdBy
- status: `pending`, `approved` o `rejected`
- reviewedBy
- reviewedAt
- rejectionReason
- createdAt
- updatedAt

## favorites/{favoriteId}
- userId
- restaurantId
- createdAt

Favoritos siguen disponibles con reglas por propietario. No se eliminan ni modifican datos existentes.