# Copia en Google Drive: el registro en Google (una sola vez)

Para que la app pueda guardar en tu Drive, Google tiene que conocerla: hay que registrarla
en la consola de Google Cloud. Es gratis, se hace una vez y no hay que copiar nada dentro de
la app. Unos 10 minutos.

La app solo pide permiso para **los ficheros que ella misma crea** (`drive.file`): no ve
nada más de tu Drive. Por eso Google no pide revisarla.

## Pasos

1. Entra en <https://console.cloud.google.com> con tu cuenta de Google.
2. Arriba, en el selector de proyectos, **Proyecto nuevo**. Nombre: `Grimorio`. Crear, y
   asegúrate de que queda elegido.
3. Menú ☰ → **APIs y servicios** → **Biblioteca**. Busca **Google Drive API** y pulsa
   **Habilitar**.
4. Menú ☰ → **Google Auth Platform** (o «Pantalla de consentimiento de OAuth») →
   **Comenzar**:
   - Nombre de la aplicación: `Grimorio`; correo de asistencia: el tuyo.
   - Público / Audiencia: **Externo**.
   - Información de contacto: tu correo. Aceptar y **Crear**.
5. En **Público** (Audiencia), pulsa **Publicar aplicación** y confirma, para que quede
   «En producción». Si se queda «En prueba», Google retira el permiso cada 7 días.
6. En **Clientes** → **Crear cliente**:
   - Tipo de aplicación: **Android**.
   - Nombre del paquete: `com.grevenil.approl`
   - Huella digital del certificado SHA-1:
     `31:48:A5:D9:7C:58:C0:96:31:C2:BC:B5:5D:9D:3C:30:48:0A:0E:9D`
   - **Crear**.

Ya está. En el móvil: Ajustes → **Copia en Google Drive** → **Conectar con Google Drive**,
elige tu cuenta y da permiso. Google puede tardar unos minutos en reconocer el registro
recién hecho: si al principio dice que no, prueba otra vez pasado un rato.

## Cómo funciona

- Carpeta **Grimorio** en tu Drive, un fichero por día: `Grimorio-2026-12-10.json`. Es lo
  mismo que «Guardar una copia» (las columnas de la hoja), sin la biblioteca de conjuros.
- Se sube sola dos minutos después de cada cambio y al salir de la app. Si no hay conexión
  no pasa nada: lo intenta en el siguiente cambio.
- Se quedan las de los últimos 15 días en que has jugado; las más viejas van a la papelera
  de Drive (de donde aún se sacan durante 30 días).
- **Recuperar una copia** enseña las que hay, y antes de cargar una dice lo que trae y pide
  confirmar.

## Si algo falla

- «No se ha dado permiso… puede que la app aún no esté registrada»: revisa el paso 6 (el
  paquete y la huella tienen que ser exactamente esos) y espera unos minutos.
- La huella es la de la firma de la app (la clave de depuración del PC del autor, la misma
  que mtglifecounter). Si algún día cambia la firma, hay que añadir la nueva en el paso 6.
