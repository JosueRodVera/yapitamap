# Configuración Cloudinary

- Cloud name: `yapitamap`
- Upload preset: `yapitamap_unsigned`
- Endpoint: `https://api.cloudinary.com/v1_1/yapitamap/image/upload`
- Carpeta: `yapitamap/restaurants`
- Flujo: multipart/form-data con `file` y `upload_preset`.

La aplicación valida JPG, JPEG, PNG y WEBP y limita las imágenes a 5 MB.

Se persisten `secure_url` y `public_id` en `imageUrl`, `imageUrls` e `imagePublicIds`.

No se utiliza API Secret ni se elimina recursos desde Flutter.

Pendiente manual: revisar en Cloudinary Console que el preset unsigned permita los formatos requeridos, carpeta, tamaño y transformación apropiados. Para eliminación estricta o cuotas avanzadas se requiere backend firmado.