# luma

A lightweight personal finance app for tracking income, expenses, budgets, and monthly spending insights.

## Stack

- **App**: Flutter (SDK `^3.5.3`), multiplataforma (Android, iOS, web, Linux, macOS, Windows).
- **Backend**: [Supabase](https://supabase.com) (auth, base de datos y storage).
- **Autenticación**: `supabase_flutter` + `google_sign_in` (Google Sign-In).
- **Navegación**: `go_router`.
- **Otras libs clave**: `pdf` + `printing` (exportar estadísticas en PDF),
  `flutter_colorpicker` (selector de color de categorías), `intl`
  (formateo de fechas/moneda).

## Estructura del repo

```
luma/
├── app/                  # Proyecto Flutter
│   ├── lib/
│   │   ├── app/          # App shell, router, theming
│   │   ├── core/         # Config, navegación, utils y widgets compartidos
│   │   └── features/     # Módulos por feature (ver abajo)
│   ├── assets/           # Imágenes, logo y fuentes
│   ├── scripts/          # Scripts de build, test y ejecución (.ps1 / .sh)
│   └── pubspec.yaml
└── db/
    └── migrations/       # Migraciones SQL del esquema de Supabase/Postgres
```

### Features (`app/lib/features`)

- `accounts` — cuentas del usuario (bancos, efectivo, tarjetas, etc.) y sus balances mensuales
- `auth` — login / registro (Supabase Auth + Google Sign-In) y preferencias del usuario
- `categories` — categorías de ingresos/gastos (color, ícono/emoji)
- `home` — dashboard / pantalla de inicio
- `invoices` — facturas asociadas a servicios
- `notifications` — notificaciones push: registro del token del dispositivo y avisos con la app abierta
- `services` — servicios recurrentes (suscripciones, facturas, etc.)
- `transactions` — movimientos (ingresos y gastos)
- `transfers` — transferencias entre cuentas

### Esquema de base de datos (`db/migrations/V001__initial_schema.sql`)

Tablas principales: `accounts`, `categories`, `transactions`, `services`,
`invoices`, `monthly_account_balances`, `device_tokens`.

### Lectura con IA (Gemini)

Dos Edge Functions leen una imagen con la API de Gemini y devuelven los datos
para que el usuario los revise. La imagen no se guarda.

- `gemini-image-reader` — foto de un ticket o factura.
- `gemini-statement-reader` — captura de las líneas de un extracto.

Secrets:

- `GEMINI_API_KEY` (obligatorio): API key de
  [Google AI Studio](https://aistudio.google.com/apikey).
- `GEMINI_MODELS` (opcional): modelos a probar en orden, separados por comas.

Por defecto se prueban `gemini-3.5-flash-lite`, `gemini-3.6-flash` y
`gemini-3.1-flash-lite`. Cada modelo tiene su propio cupo: si uno responde 404,
429, 500, 502, 503 o 504, o falla la red, se pasa al siguiente. Con 400, 401 o
403 no se reintenta. Los modelos que agregues deben admitir
`thinkingLevel: "minimal"`. En los logs, `scan_answered` indica qué modelo
respondió y `gemini_model_failed` cuál falló.

Cada función tiene su propia copia de `gemini.ts`, porque el editor del panel de
Supabase solo ve los archivos de una función. Todo cambio va en las dos copias.

Despliegue desde el panel, en cada función: en **Code**, actualizá `index.ts` y
`gemini.ts` y recién entonces usá **Deploy updates**. El panel descarta los
archivos que `index.ts` no importa. Los archivos `*.test.ts` no se suben.

Con la CLI:

```sh
supabase functions deploy gemini-image-reader
supabase functions deploy gemini-statement-reader
```

### Notificaciones push

Un job de `pg_cron` invoca una vez por día, a las 12:00 GMT, la Edge Function
`send-daily-notifications` (`supabase/functions/send-daily-notifications`) con
`{"force": true}`. La función envía por FCM a los dispositivos de
`device_tokens`: facturas que vencen hoy, facturas del mes sin cargar, cuentas
con 5 días o más sin actualizar y vencidas sin resolver (facturas pendientes y
servicios del mes sin factura). Las cuentas y las vencidas llegan agrupadas en un
aviso por usuario; el de vencidas se repite a diario hasta resolverlas. Los
servicios sin factura solo se revisan en el mes en curso. La fecha de referencia
se calcula en `Europe/Madrid`. La consulta es `notifications_due`
(`V005__overdue_invoice_notifications.sql`) y solo la puede ejecutar
`service_role`.

El horario es fijo en GMT, así que la hora local de llegada cambia con el
horario de verano: 13:00 (invierno) o 14:00 (verano) en España, y 09:00 en
Argentina, que no cambia de hora. Si se suman usuarios en otras zonas, conviene
revisar este esquema.

Puesta en marcha (una sola vez):

1. Aplicá `V002` a `V005` en Supabase y habilitá las extensiones `pg_cron` y
   `pg_net`.
2. En Firebase, generá una clave de cuenta de servicio (Configuración del
   proyecto → Cuentas de servicio) y guardala fuera del repo.
3. Configurá los secrets y desplegá la función (sin verificación de JWT; la
   autenticación es el header `x-cron-secret`):

```sh
supabase secrets set FCM_SERVICE_ACCOUNT="$(cat service-account.json)" \
  CRON_SECRET=<secreto>
supabase functions deploy send-daily-notifications --no-verify-jwt
```

4. En el SQL Editor, guardá el secreto en Vault y programá el job:

```sql
select vault.create_secret('<CRON_SECRET>', 'cron_secret');
select cron.schedule(
  'send-daily-notifications',
  '0 12 * * *',
  $$ select net.http_post(
    url := 'https://<PROJECT_REF>.supabase.co/functions/v1/send-daily-notifications',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')
    ),
    body := '{"force": true}'::jsonb,
    timeout_milliseconds := 60000
  ); $$
);
```

Para probar, primero con `{"dry_run": true, "force": true}` (lista lo que se
enviaría sin llamar a FCM) y después con `{"force": true}`:

```sh
curl -X POST https://<PROJECT_REF>.supabase.co/functions/v1/send-daily-notifications \
  -H "x-cron-secret: <secreto>" -d '{"dry_run": true, "force": true}'
```

Notas:

- Los avisos salen solo por push: no hay un camino local de respaldo, así que
  sin servidor (por ejemplo con el proyecto pausado) no llega ninguno.
- Con la app abierta en Android, el sistema no muestra el push por sí solo: la
  app lo muestra como una notificación local.
- Una llamada manual sin `force` (body vacío) envía únicamente si en
  `Europe/Madrid` son las 9. El job diario manda `force` y no depende de la
  hora. La zona y la hora son constantes en `index.ts`.
- Si la corrida diaria falla, no se reintenta hasta el día siguiente.
- Los tokens que FCM informa como inválidos se borran de `device_tokens`; el
  resto de los errores no borra nada.
- Los proyectos del plan gratuito de Supabase se pausan tras un período de
  inactividad, y mientras estén pausados no se envía nada.

#### Web (PWA)

La PWA recibe el mismo aviso diario por Web Push (Chrome, Edge y Android; no
se da soporte a iPhone/Safari). Usa las mismas piezas: el job de `pg_cron`, la
función y `device_tokens` (con `platform = 'web'`).

1. En Firebase → Configuración del proyecto → Tus apps, agregá una app Web y
   copiá `apiKey`, `appId`, `messagingSenderId` y `projectId`.
2. En Firebase → Cloud Messaging → Web Push certificates, generá el par de
   claves y copiá la clave pública (VAPID).
3. Cargá los cinco valores como secrets de GitHub: `FIREBASE_WEB_API_KEY`,
   `FIREBASE_WEB_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`,
   `FIREBASE_PROJECT_ID` y `FIREBASE_VAPID_KEY`. El workflow de Cloudflare
   Pages los pasa a la app (`--dart-define-from-file`) y
   `app/scripts/configure_web_push.sh` los escribe en
   `build/web/firebase-messaging-sw.js` después del build. Son valores
   públicos, como los de Supabase.
4. Volvé a desplegar la PWA, activá las notificaciones en Preferencias y
   aceptá el permiso del navegador. Verificá que aparezca una fila con
   `platform = 'web'` en `device_tokens` y probá con `dry_run` y `force`.

Notas de la versión web:

- Sin ninguna de las cinco variables, la PWA se publica sin push y el switch
  queda deshabilitado, como antes. Con solo algunas, el deploy falla para no
  publicar una configuración a medias.
- Con la PWA abierta y enfocada no se muestra el aviso; con la PWA cerrada o en
  segundo plano lo muestra el service worker.
- Si el navegador bloquea el permiso, el switch queda activado pero no llega
  nada: hay que habilitarlo desde la configuración del sitio.
- En desarrollo local (`flutter run -d chrome`) el service worker conserva sus
  marcadores y push no funciona; solo se prueba en el build desplegado.
- La versión del SDK de Firebase del service worker (10.14.1) está fijada en
  `app/web/firebase-messaging-sw.js`.

## Entorno de desarrollo (Render)

Render aloja la landing de desarrollo (`web/`), definida en
`.render/render.yaml`. La PWA de desarrollo está en Cloudflare Pages (ver más
abajo).

- **URL:** https://luma-gab4.onrender.com
- **Pull requests:** los que apuntan a `development` ejecutan lint, tests y
  build de la web, y los tests de la app, según las carpetas que cambien. La
  subida de versión solo se exige hacia `main`.
- **Rama:** `development`. Para probar cambios, mergealos en esa rama.
- **Deploy:** workflow **Web Deploy Render**. Cada push a `development`
  que modifica `web/` ejecuta lint, tests y build, y si pasan pide a Render que
  publique ese commit. El autodeploy de Render está desactivado.
- **Build:** configuración `development` de Angular: sin optimizar y con source
  maps, publicado en la raíz, sin Analytics y con `noindex`. La misma
  configuración usan `ng serve` y los tests.

Alta (una sola vez):

1. En Render → **New** → **Blueprint**, conectá este repositorio, elegí la rama
   `development` y completá **Blueprint Path** con `.render/render.yaml`.
2. En el servicio → **Settings** → **Deploy Hook**, copiá la URL.
3. En GitHub → Settings → Environments → `development`, creá el secret
   `RENDER_LANDING_DEPLOY_HOOK_URL` con esa URL.
4. Si Render asigna otra URL al sitio, actualizá `siteUrl` en
   `web/src/environments/environment.development.ts`.

El workflow solo confirma que Render recibió el pedido: el resultado del deploy
se revisa en el panel de Render.

## PWA de desarrollo (Cloudflare Pages)

La PWA de desarrollo se publica como *preview* del mismo proyecto de Cloudflare
Pages que producción (`luma`), sin crear otro proyecto ni otra rama:

- **URL:** https://development.luma-e16.pages.dev (el dominio de `luma` lleva un
  sufijo propio de la cuenta; si cambia, copialo desde el panel de Cloudflare)
- **Deploy:** workflow **PWA Deploy Cloudflare Pages Development**. Cada push a
  `development` que modifica `app/` ejecuta los tests, compila la PWA y la
  publica con `--branch=development`. Cualquier rama distinta de la de
  producción (`main`) se publica como preview, así que este workflow no puede
  pisar producción.
- **Entorno:** `APP_ENV=development` (cinta DEV) y la base Supabase de
  desarrollo. No incluye notificaciones push: no lee las variables
  `FIREBASE_WEB_*`.
- **Indexado:** Cloudflare envía `X-Robots-Tag: noindex` en todas las previews.

Alta (una sola vez):

1. En GitHub → Settings → Secrets and variables → Actions, cargá como secrets de
   Repository `CLOUDFLARE_ACCOUNT_ID` y `CLOUDFLARE_API_TOKEN` (permiso Account →
   Cloudflare Pages → Edit). Los usan las dos PWA, la de producción y la de
   desarrollo, y el permiso de Pages es de toda la cuenta, no de un proyecto.
2. En Supabase de desarrollo → Authentication → URL Configuration → **Redirect
   URLs**, agregá `https://development.luma-e16.pages.dev/**`. Sin eso, Supabase
   ignora el destino que envía la app y manda al usuario a **Site URL**; si esa
   URL no es la de la PWA, el login con Google termina en otra página.
3. Opcional: en Cloudflare → Workers & Pages → `luma` → Settings → General,
   activá la política de acceso de las previews para limitarlas a tu cuenta. No
   protege la URL de producción.

## Secrets de GitHub

Los valores que cambian según el entorno van en Settings → Environments, y cada
workflow declara cuál usa con `environment:`.

| Dónde | Secrets | Ramas |
|---|---|---|
| `production` | `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_SERVER_CLIENT_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_SERVICE_ACCOUNT` | `main` |
| `development` | `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_SERVER_CLIENT_ID`, `RENDER_LANDING_DEPLOY_HOOK_URL` | `development` |
| Repository | Firma de Android (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`), `FIREBASE_ANDROID_GOOGLE_SERVICES_BASE64`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN` y las variables `FIREBASE_*` de la web (`FIREBASE_WEB_API_KEY`, `FIREBASE_WEB_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_VAPID_KEY`) | — |

Criterio: va en Repository lo que usan los dos entornos (la firma y el
`google-services.json` de las dos APK, Cloudflare en las dos PWA) y los valores
públicos de la web de Firebase, que comparte un único proyecto. Va en un entorno
lo que cambia entre producción y desarrollo, o una credencial que solo usa uno.

`FIREBASE_SERVICE_ACCOUNT` es una credencial con acceso administrativo: tenela
únicamente en `production`, donde solo la leen los jobs que corren en `main`. Un
secret de Repository lo puede leer cualquier workflow del repositorio.

No dejes en Repository un secret con el mismo nombre que uno de entorno: si al
entorno le falta, GitHub usa ese valor sin avisar.

## Rollback de la web

La web (Angular, `web/`) se publica en GitHub Pages con el workflow
**Web Deploy GitHub Pages** y se puede volver a una versión anterior sin
modificar el código:

1. Identificar el commit (o tag) de la última versión correcta en el historial
   de `main`.
2. En GitHub → Actions → **Web Deploy GitHub Pages** → **Run workflow**,
   elegir la rama `main` y completar el campo `ref` con el SHA o el tag.
3. Esperar a que terminen `Build`, `Deploy` y `Lighthouse`. El workflow vuelve
   a ejecutar lint, tests y build sobre ese commit antes de publicarlo.

Condiciones:

- El `ref` debe pertenecer al historial de `main`; si no, el job `Build` falla
  y no se publica nada.
- Si se deja `ref` vacío, se publica el último commit de `main`.
- El rollback no modifica `main`. Para que la versión anterior se mantenga en
  los próximos despliegues hay que revertir el cambio con un pull request
  (`git revert <sha>`).

## Configuración

Las variables de entorno (Supabase y Google) no se empaquetan como archivo:
se compilan dentro de la app con `--dart-define-from-file`.

1. Copiá `app/.env.example` a `app/.env` (está en `.gitignore`) y completalo:
   `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` y `GOOGLE_SERVER_CLIENT_ID`. Para
   push en la PWA también van las cinco variables `FIREBASE_*` (ver "Web (PWA)"
   en Notificaciones push).
   `APP_ENV` define la cinta de entorno: con `production` no se muestra; con
   `local`, `test` o `staging` muestra ese nombre; sin valor o con cualquier
   otro, `DEV`. Los workflows de producción ya envían `production`.
   El login nativo con Google está configurado solo para Android; en la web se
   usa el flujo OAuth de Supabase.
2. Pasá el archivo en cada comando, desde `app/`:

```sh
flutter run -d chrome --web-port=5005 --dart-define-from-file=.env
flutter build web --dart-define-from-file=.env
flutter build apk --dart-define-from-file=.env
```

Solo van ahí valores públicos por diseño (URL y publishable key de Supabase,
client IDs de Google); la seguridad de los datos depende de las políticas RLS.
Nunca pongas una `service_role` key ni ningún secreto en estas variables: al
quedar compiladas, cualquiera puede extraerlas del build.

Si compilás en CI (por ejemplo GitHub Actions), definí esas variables como
secrets/variables y generá el `.env` antes del build, o pasá cada una con
`--dart-define=NOMBRE=valor`.

### Scripts

En `app/scripts/` hay un script por tarea, en PowerShell (`.ps1`) y en shell
(`.sh`). Se pueden ejecutar desde cualquier carpeta, por ejemplo desde la raíz
del repo, y todos muestran los mismos logs: qué hacen, el comando exacto,
el resultado y el tiempo total.

| Tarea | PowerShell | Shell |
| --- | --- | --- |
| Compilar un APK debug en `app/dist/` | `.\app\scripts\build_apk.ps1` (`-Install` lo instala con adb) | `./app/scripts/build_apk.sh` (`INSTALL=1`) |
| Ejecutar los tests | `.\app\scripts\test.ps1 [args de flutter test]` | `./app/scripts/test.sh [args de flutter test]` |
| Ejecutar la app en Chrome (puerto 5005) | `.\app\scripts\run.ps1` (`-Port`, `-Device`) | `./app/scripts/run.sh` (`PORT`, `DEVICE`) |

La compilación y la ejecución necesitan `app/.env` (ver Configuración).

### App de desarrollo (Android)

Solo con `APP_ENV=production` la app usa el ID `io.luma.app` y el nombre "Luma".
Con cualquier otro valor (`development`, `local`, `test`, `staging` o ninguno)
usa el ID `io.luma.app.dev` y el nombre "Luma Dev", así que se instala junto a
la de producción.

Para compilarla, ese ID tiene que estar registrado (una sola vez):

- En Firebase, como app Android del mismo proyecto, y con el
  `google-services.json` actualizado en local y en el secret
  `FIREBASE_ANDROID_GOOGLE_SERVICES_BASE64`.
- En Google Cloud, como cliente OAuth de Android con la huella SHA-1 de la
  clave de firma, en el mismo proyecto que `GOOGLE_SERVER_CLIENT_ID`. Los
  builds locales (`scripts/build_apk`) se firman con la clave de depuración, así
  que para iniciar sesión en ellos hace falta también esa huella.

El workflow **App Deploy Distribute GitHub Releases** la publica en GitHub Releases
(`vX.Y.Z-dev.N`, marcada como la última) con cada push a `development` que
modifica `app/`, después de ejecutar los tests. Como el repositorio es público,
cualquiera puede descargarla. El archivo siempre se llama `luma-dev.apk`, así
que este enlace sirve siempre la última compilación:

```text
https://github.com/diegodanielcaceres10/luma/releases/latest/download/luma-dev.apk
```

Usa los secrets de firma y de Google del repositorio, y `SUPABASE_URL` y
`SUPABASE_PUBLISHABLE_KEY` del entorno `development`. En ese proyecto de
Supabase tienen que estar las migraciones, el login con Google y la función
`check-app-version` con `CURRENT_APP_VERSION` y `MIN_APP_VERSION`.

### Crashlytics (Android)

Crashlytics necesita el `google-services.json` de la app Android registrada en
Firebase (`io.luma.app`). No se commitea (está en `app/android/.gitignore`) y
sin él el build de Android falla:

- **Local:** descargalo desde la consola de Firebase (Configuración del
  proyecto → tu app Android) y guardalo en `app/android/app/google-services.json`.
- **CI:** guardalo codificado en base64 como secret `FIREBASE_ANDROID_GOOGLE_SERVICES_BASE64`
  (`base64 -w0 google-services.json` en Linux, `base64 -i google-services.json`
  en macOS). El workflow de distribución lo restaura antes de compilar.
