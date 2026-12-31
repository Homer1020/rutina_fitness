# Rutina Fitness

Aplicación Flutter para definir objetivos, crear rutinas, planificar entrenamientos y seguir sesiones guiadas. Usa Firebase Authentication para las cuentas y Cloud Firestore para sincronizar los datos personales.

## Funcionalidades

- Registro e inicio de sesión con correo y contraseña o Google.
- Catálogo en español con búsqueda, fichas, instrucciones e imágenes de ejercicios.
- Objetivos con meta semanal y progreso calculado a partir de las sesiones completadas.
- Rutinas editables con ejercicios, series, repeticiones o duración y descansos.
- Plantillas que crean un objetivo, rutinas y varias semanas de sesiones programadas.
- Calendario semanal y mensual sobre las mismas sesiones.
- Reproductor guiado, historial y valoración de sesión de 1 a 5 con comentario opcional.

## Requisitos

- Flutter estable con Dart `3.13.3` o compatible con la restricción de `pubspec.yaml`.
- Android Studio y Android SDK para ejecutar o compilar Android; Xcode en macOS para compilar iOS.
- Proyecto Firebase para probar autenticación y guardar datos reales.
- Node.js 22 o posterior y Java 17 o posterior para las pruebas de reglas de Firestore.

## Configurar Firebase

1. Crea un proyecto en Firebase y una app para cada plataforma que vayas a probar. Habilita **Correo electrónico/contraseña** y **Google** en Authentication y crea la base de Cloud Firestore.
2. Registra Android con el identificador de paquete `com.rutinafitness.rutina_fitness`. Para iOS, el identificador actual del proyecto es `com.rutinafitness.rutinaFitness`.
3. Obtén `apiKey` y `appId` de la app de cada plataforma, junto con `messagingSenderId` y `projectId` del proyecto. La app lee estos valores mediante `--dart-define`; no carga automáticamente `google-services.json`, `GoogleService-Info.plist` ni archivos `.env`.
4. Para Google en Android, registra en Firebase las huellas SHA-1 y SHA-256 de la firma que uses y pasa el ID de cliente OAuth de tipo **Aplicación web** como `GOOGLE_WEB_CLIENT_ID`. Puedes ver las huellas de desarrollo desde PowerShell:

   ```powershell
   Push-Location 'android'
   .\gradlew.bat signingReport
   Pop-Location
   ```

5. Para Google en iOS, pasa el cliente iOS como `GOOGLE_IOS_CLIENT_ID` y configura su esquema URL inverso en `ios/Runner/Info.plist` (`CFBundleURLTypes`). Usa el `REVERSED_CLIENT_ID` de la configuración OAuth de iOS.
6. Para web, agrega `localhost` y el dominio de producción a los dominios autorizados de Firebase Authentication. El inicio de Google usa una ventana emergente.

### Variables `--dart-define`

Las siguientes variables son las que consume `lib/core/config/firebase_config.dart`:

| Variable | Uso |
| --- | --- |
| `FIREBASE_MESSAGING_SENDER_ID` | Requerida en todas las plataformas. |
| `FIREBASE_PROJECT_ID` | Requerida en todas las plataformas. |
| `FIREBASE_WEB_API_KEY` y `FIREBASE_WEB_APP_ID` | Configuración específica de web. |
| `FIREBASE_ANDROID_API_KEY` y `FIREBASE_ANDROID_APP_ID` | Configuración específica de Android. |
| `FIREBASE_IOS_API_KEY` y `FIREBASE_IOS_APP_ID` | Configuración específica de iOS. |
| `FIREBASE_API_KEY` y `FIREBASE_APP_ID` | Alternativa común si se usa una sola plataforma; se usan como fallback. |
| `GOOGLE_WEB_CLIENT_ID` | Cliente OAuth web usado como `serverClientId` en Android. |
| `GOOGLE_IOS_CLIENT_ID` | Cliente OAuth iOS. |
| `FIREBASE_AUTH_DOMAIN` | Opcional; por defecto es `<projectId>.firebaseapp.com`. |
| `FIREBASE_STORAGE_BUCKET`, `FIREBASE_MEASUREMENT_ID`, `IOS_BUNDLE_ID` | Opcionales. |

Ejemplo para ejecutar en un emulador Android (reemplaza los valores y el ID del dispositivo):

```powershell
flutter devices
flutter run -d 'emulator-5554' `
  '--dart-define=FIREBASE_ANDROID_API_KEY=PEGA_API_KEY' `
  '--dart-define=FIREBASE_ANDROID_APP_ID=PEGA_ANDROID_APP_ID' `
  '--dart-define=FIREBASE_MESSAGING_SENDER_ID=PEGA_SENDER_ID' `
  '--dart-define=FIREBASE_PROJECT_ID=PEGA_PROJECT_ID' `
  '--dart-define=GOOGLE_WEB_CLIENT_ID=PEGA_CLIENT_ID_WEB'
```

Para web usa `flutter run -d chrome` y las variables `FIREBASE_WEB_API_KEY` / `FIREBASE_WEB_APP_ID`. Para iOS usa las variables `FIREBASE_IOS_*` y `GOOGLE_IOS_CLIENT_ID`.

**Seguridad:** los valores de configuración Firebase y OAuth que se pasan con `--dart-define` quedan incluidos en la aplicación compilada; no son un almacén de secretos. No pases contraseñas, claves privadas, tokens de servidor ni credenciales de cuentas de servicio. La API key de Firebase tampoco sustituye las reglas de Firestore: mantenlas restringidas y considera configurar Firebase App Check antes de distribuir públicamente.

## Reglas de Firestore

Las reglas de `firestore.rules` permiten acceder solo a documentos bajo `users/{uid}/...` cuando el UID autenticado coincide con el propietario. Publícalas en tu proyecto Firebase después de iniciar sesión en Firebase CLI:

```powershell
npx firebase-tools login
npx firebase-tools deploy '--only=firestore:rules' '--project=TU_PROJECT_ID'
```

Comprueba que `TU_PROJECT_ID` sea el mismo que pasas como `FIREBASE_PROJECT_ID`.

## Catálogo y atribución

La app usa `open-exercises-3d` versión `1.2.0`, fijada al commit `2e71b32c9f78c1c9302772638204fbfafae1e86c`. El catálogo español se conserva localmente después de descargarlo y las imágenes se descargan bajo demanda y se mantienen en caché. La caché limita el uso a seis imágenes consultadas de hasta 350 KiB cada una. Se muestran los créditos y las licencias publicados por la fuente, incluida la atribución general CC BY-SA 4.0. El contenido es informativo y no sustituye consejo médico.

## Ejecutar

Desde la raíz del proyecto:

```powershell
flutter pub get
flutter devices
flutter run
```

Si usas Firebase, pasa al comando `flutter run` los mismos argumentos `--dart-define` mostrados arriba. Sin configuración Firebase, la app abre en modo de configuración y la autenticación/datos remotos no estarán disponibles.

## Pruebas

Pruebas Flutter y análisis estático:

```powershell
flutter analyze
flutter test
```

Pruebas de reglas con Firebase Emulator (instala las dependencias de Node desde el lockfile):

```powershell
npm ci
npm run test:rules
```

## Compilar Android

Para una APK de depuración:

```powershell
flutter build apk --debug
```

El artefacto queda en `build\app\outputs\flutter-apk\app-debug.apk`. Si la app usa Firebase, pasa los mismos argumentos `--dart-define` también a `flutter build apk`. Para una compilación `--release` que se distribuya, configura primero una clave de firma release propia y guárdala fuera del repositorio. **La configuración actual de Gradle firma release con la clave debug y no es apta para publicar en Play Store.**

## Antes de subir cambios a Git

- Conserva `pubspec.lock` y `package-lock.json` en el repositorio para reproducir dependencias.
- No subas archivos `.env` reales, claves privadas/keystores ni credenciales de cuenta de servicio. El `.gitignore` excluye también configuraciones nativas locales de Firebase.
- Revisa `git status` y el contenido de cada archivo antes de crear el primer commit; `.gitignore` no deja de rastrear archivos que ya se añadieron al índice.
- Si vas a publicar el código como proyecto de código abierto, elige y añade una licencia para el código de la app; la licencia del catálogo de ejercicios no licencia automáticamente este repositorio.