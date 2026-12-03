# Guía rápida: Conectar GymFlow con tu Google Drive y Google Sheets

GymFlow funciona **100% offline** desde el primer segundo, y cuando conectas tu cuenta de Google crea automáticamente:
- Una **carpeta** en tu Google Drive (por defecto: `GymFlow - Rutinas`).
- Una hoja de **Google Sheets** dentro de esa carpeta (`GymFlow_Registros`) con 4 pestañas:
  1. `Registros` (cada serie completada: fecha, rutina, ejercicio, peso, reps, volumen y 1RM estimado)
  2. `Rutinas` (tus plantillas configuradas)
  3. `Medidas` (peso corporal, % grasa y medidas)
  4. `Resumen_PRs` (tus récords personales por ejercicio)

Además usa el permiso mínimo `https://www.googleapis.com/auth/drive.file`, lo cual es seguro para uso personal y **facilita la aprobación de Google si decides vender la app en el futuro** (cada usuario guarda todo en su propio Drive sin que pagues servidor).

---

## Paso 1: Crear tu Client ID gratis en Google Cloud (3 minutos)

1. Entra a [Google Cloud Console](https://console.cloud.google.com/) e inicia sesión con tu cuenta de Google.
2. Crea un proyecto nuevo (por ejemplo: **GymFlow**).
3. En el menú lateral ve a **APIs y servicios → Biblioteca** y habilita estas 2 APIs:
   - **Google Drive API**
   - **Google Sheets API**
4. Ve a **APIs y servicios → Pantalla de consentimiento de OAuth**:
   - Tipo de usuario: **Externo** → Crear.
   - Nombre de la app: `GymFlow`, correo de soporte y de desarrollador: tu Gmail.
   - En **Permisos (Scopes)**: agrega `https://www.googleapis.com/auth/drive.file`.
   - En **Usuarios de prueba**: agrega tu propio correo de Gmail.
5. Ve a **APIs y servicios → Credenciales → Crear credenciales → ID de cliente de OAuth**:
   - Tipo de aplicación: **Aplicación web**.
   - Nombre: `GymFlow PWA`.
   - En **Orígenes de JavaScript autorizados**, agrega:
     - `http://localhost:8080` (para pruebas locales en tu PC)
     - Tu dominio futuro cuando la publiques (por ejemplo `https://tu-usuario.github.io`)
   - Haz clic en **Crear** y copia el **ID de cliente** (`xxxx.apps.googleusercontent.com`).

---

## Paso 2: Conectar dentro de la app

1. Abre **GymFlow** y ve a la pestaña **Google Sync**.
2. Pega tu **Google OAuth Client ID**.
3. (Opcional) Cambia el nombre de la carpeta en Drive o del Google Sheet.
4. Toca **"Conectar, crear carpeta y sincronizar"**.
5. Inicia sesión con Google y acepta el permiso. ¡Listo! Verás el botón **"Abrir mi Google Sheet"** para consultar tu archivo en Google Drive.

---

## Paso 3: Usar GymFlow desde tu teléfono (Android y iPhone)

### Para probar hoy en tu PC:
```powershell
flutter run -d chrome --web-port=8080
```

### Para compilar la PWA lista para subir gratis (GitHub Pages / Netlify / Vercel / Firebase Hosting):
```powershell
flutter build web --release
```
La carpeta generada en `build/web` es tu PWA lista para publicar. Una vez en HTTPS:
- **En Android (Chrome):** abre la URL → menú `⋮` → **Instalar aplicación** / **Agregar a pantalla de inicio**.
- **En iPhone (Safari):** abre la URL → botón **Compartir** → **Agregar a inicio**.

### Si más adelante decides venderla en Play Store / App Store:
El proyecto ya está creado con soporte `--platforms=web,android,ios`, por lo que podrás compilar el APK/AAB de Android (`flutter build apk --release`) o el proyecto de iOS sobre exactamente la misma base de código.
