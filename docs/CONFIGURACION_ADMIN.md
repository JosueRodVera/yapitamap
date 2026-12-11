# Configuración del administrador

## Asignación segura

1. Crear o seleccionar la cuenta en Firebase Authentication.
2. Abrir Firestore.
3. Abrir `users/{uid}`.
4. Establecer `role` en `admin`.
5. Cerrar y volver a iniciar sesión en YapaMap.

El registro y el perfil de Flutter no pueden asignar el rol administrador. Las credenciales no deben guardarse en el proyecto.

## Alternativa Admin SDK

Se puede crear un proceso administrativo externo con Firebase Admin SDK que lea la cuenta y establezca `users/{uid}/role = admin`.

No se debe desplegar un endpoint público que permita asignar roles.
