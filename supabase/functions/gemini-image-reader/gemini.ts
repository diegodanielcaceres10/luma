// Calls the Gemini API trying an ordered list of models: each one has its own
// free tier quota, so the next one can answer when the previous one cannot.
//
// Every model in the list must accept the same request body, including
// thinkingLevel "minimal".
//
// gemini-image-reader and gemini-statement-reader each keep an identical copy
// of this file: apply every change to both.

export const DEFAULT_MODELS = [
  "gemini-3.5-flash-lite",
  "gemini-3.6-flash",
  "gemini-3.1-flash-lite",
];

const GEMINI_BASE_URL = "https://generativelanguage.googleapis.com/v1beta/models";

// Quota reached, model retired or service failing: another model may work.
// Other statuses (bad request, bad key) would fail the same way on all of them.
const FALLBACK_STATUSES = new Set([404, 429, 500, 502, 503, 504]);

/** Reads a comma separated list of models, such as the GEMINI_MODELS secret. */
export function parseModels(raw: string | undefined): string[] {
  const models = (raw ?? "")
    .split(",")
    .map((name) => name.trim())
    .filter((name) => name.length > 0);
  return models.length > 0 ? [...new Set(models)] : DEFAULT_MODELS;
}

export type GeminiFailure = {
  model: string;
  /** Null when there was no HTTP response at all. */
  status: number | null;
  /** Raw detail: redact it before logging. */
  errorText: string;
};

export type GeminiResult =
  | { model: string; response: Response }
  | (GeminiFailure & { response: null });

export async function generateWithFallback(options: {
  apiKey: string;
  models: string[];
  body: unknown;
  onFailure?: (failure: GeminiFailure) => void;
  fetchFn?: typeof fetch;
}): Promise<GeminiResult> {
  const { apiKey, models, onFailure, fetchFn = fetch } = options;
  const body = JSON.stringify(options.body);
  let last: GeminiFailure = { model: "", status: null, errorText: "No models to try." };

  for (const model of models) {
    try {
      const response = await fetchFn(
        `${GEMINI_BASE_URL}/${encodeURIComponent(model)}:generateContent`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            // Sent as a header so it never shows up in a URL (and in any error
            // message that repeats it).
            "x-goog-api-key": apiKey,
          },
          body,
        },
      );
      if (response.ok) return { model, response };
      last = { model, status: response.status, errorText: await response.text() };
    } catch (err) {
      last = { model, status: null, errorText: String((err as Error)?.message ?? err) };
    }

    onFailure?.(last);
    if (last.status !== null && !FALLBACK_STATUSES.has(last.status)) break;
  }

  return { ...last, response: null };
}
