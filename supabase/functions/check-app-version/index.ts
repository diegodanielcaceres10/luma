// Receives the installed app version (X.Y.Z, the "+N" build is ignored, as in
// app/scripts/check_version.sh) and compares it with two values configured as
// secrets of this function, to decide whether the app can keep being used as
// is, should be updated, or has to be blocked.
//
// Request (POST):
//   { "version": "1.0.1" }
//
// Response (200):
//   {
//     "status": "updated" | "outdated_but_usable" | "blocked",
//     "installed_version": "1.0.1",
//     "current_version": "1.1.0",
//     "min_version": "1.0.0",
//     "message": "..."
//   }
//
// The app picks its own text from `status`. `message` is kept for app versions
// that still show it (and require the field to read the response).
//
// Rules (installed = received version):
//   1. installed >= current_version        -> "updated"             (up to date)
//   2. min_version <= installed < current  -> "outdated_but_usable" (usable, should update)
//   3. installed < min_version             -> "blocked"             (must update)
//
// Environment variables (set them with `supabase secrets set`, never commit
// values):
//   CURRENT_APP_VERSION → latest published version (for example in Firebase
//                          App Distribution), e.g. "1.1.0"
//   MIN_APP_VERSION     → oldest version that can still use the app,
//                          e.g. "1.0.0"
//
// Deploy:
//   supabase functions deploy check-app-version
//   supabase secrets set CURRENT_APP_VERSION=1.1.0 MIN_APP_VERSION=1.0.0
//
// To publish a new version: update CURRENT_APP_VERSION (and MIN_APP_VERSION if
// needed) with `supabase secrets set`. The function does not need a redeploy.

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type Status = "updated" | "outdated_but_usable" | "blocked";

function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

// Compares two "X.Y.Z" versions (anything after a "+" is ignored). Returns
// -1, 0 or 1, like an Array.prototype.sort comparator.
function compareVersions(a: string, b: string): number {
  const partsOf = (v: string) =>
    v
      .split("+")[0]
      .split(".")
      .map((p) => parseInt(p, 10) || 0);

  const aParts = partsOf(a);
  const bParts = partsOf(b);

  for (let i = 0; i < 3; i++) {
    const diff = (aParts[i] ?? 0) - (bParts[i] ?? 0);
    if (diff !== 0) return diff > 0 ? 1 : -1;
  }
  return 0;
}

function isValidVersion(v: unknown): v is string {
  return typeof v === "string" && /^\d+\.\d+\.\d+(\+\d+)?$/.test(v);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const currentVersion = Deno.env.get("CURRENT_APP_VERSION");
    const minVersion = Deno.env.get("MIN_APP_VERSION");
    if (!currentVersion || !minVersion) {
      return jsonResponse({ error: "CURRENT_APP_VERSION and/or MIN_APP_VERSION are not set." }, 500);
    }

    const { version } = await req.json();
    if (!isValidVersion(version)) {
      return jsonResponse({ error: "'version' is missing or is not in X.Y.Z format (e.g. '1.0.1')." }, 400);
    }

    let status: Status;
    let message: string;

    if (compareVersions(version, currentVersion) >= 0) {
      status = "updated";
      message = "La app está actualizada.";
    } else if (compareVersions(version, minVersion) >= 0) {
      status = "outdated_but_usable";
      message = "Hay una nueva versión disponible. Te recomendamos actualizar.";
    } else {
      status = "blocked";
      message =
        "Esta versión de la app ya no está disponible.\n" +
        "Comunicate con el administrador para conseguir la versión actualizada.";
    }

    return jsonResponse(
      {
        status,
        installed_version: version,
        current_version: currentVersion,
        min_version: minVersion,
        message,
      },
      200,
    );
  } catch (err) {
    return jsonResponse({ error: `Unexpected error: ${(err as Error).message}` }, 500);
  }
});