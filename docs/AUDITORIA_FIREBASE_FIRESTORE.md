# Auditoría Firebase / Firestore

## Estado confirmado
- Proyecto Android configurado: `yapitamap`.
- Firebase Authentication se inicializa desde `firebase_options.dart`.
- Firestore usa la colección `restaurants` y se añadió soporte seguro para `users`.
- El registro crea `users/{uid}` con rol `user`.
- El inicio de sesión recupera el perfil si falta.
- Las consultas públicas ahora requieren `status == approved`.
- Las solicitudes propias se separan de los restaurantes públicos.

## Problema corregido
Las reglas anteriores exigían campos obsoletos `latitude` y `longitude`, permitían leer todos los restaurantes autenticados y no protegían roles ni estados. También el repositorio escuchaba toda la colección, lo que podía producir lecturas incompatibles con reglas.

## Pendiente manual
No se desplegaron las reglas. Deben desplegarse desde Firebase CLI después de validarlas:

`firebase deploy --only firestore:rules`

El propietario debe asignar los administradores desde Firebase Console o un backend administrativo. Nunca desde la aplicación.