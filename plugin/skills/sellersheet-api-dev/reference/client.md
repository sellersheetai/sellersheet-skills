# One client module

Every file of the project calls these functions; nothing else knows the URL or the key.
Both versions do the same five things: read the key from the environment, raise on any non-2xx
with the sentence and the code, wait `Retry-After` once on 429 / 503, pace calls under the edge
limit, and loop pages.

## Python (`sellersheet_client.py`, needs `requests`)

```python
"""SellerSheet Tool API client. The key comes from SELLERSHEET_API_KEY (environment or .env)."""
import os
import time

import requests

BASE = "https://api.sellersheetai.com/api/v1"
MIN_GAP_S = 0.8          # ≤ 13 calls per 10 s from one address, with room to spare
_last_call = 0.0


class SellerSheetError(Exception):
    def __init__(self, status: int, body: dict, request_id: str | None):
        self.status, self.body, self.request_id = status, body, request_id
        self.error_code = body.get("error_code")
        self.human_action = body.get("human_action") or ""
        message = (body.get("notification") or {}).get("message") or body.get("message") or str(body)
        super().__init__(f"{status} {self.error_code}: {message} (request {request_id})")


def _key() -> str:
    key = os.environ.get("SELLERSHEET_API_KEY")
    if not key and os.path.exists(".env"):            # a .env next to the script, never committed
        for line in open(".env", encoding="utf-8"):
            name, _, value = line.strip().partition("=")
            if name == "SELLERSHEET_API_KEY":
                key = value.strip().strip('"').strip("'")
    if not key:
        raise RuntimeError("Set SELLERSHEET_API_KEY (a SellerSheet API key) in the environment or .env")
    return key


def _retry_after(r) -> float:
    try:
        return min(max(float(r.headers.get("Retry-After", "5")), 1.0), 60.0)
    except ValueError:                                # an HTTP date or junk: a safe default
        return 5.0


def call(tool: str, args: dict | None = None, *, retry: bool = True) -> dict:
    """POST one tool; return the envelope's `data`. Raises SellerSheetError on any non-2xx."""
    global _last_call
    wait = MIN_GAP_S - (time.monotonic() - _last_call)
    if wait > 0:
        time.sleep(wait)
    _last_call = time.monotonic()
    r = requests.post(f"{BASE}/tools/{tool}", json=args or {}, timeout=130,
                      headers={"Authorization": f"Bearer {_key()}"})
    if r.status_code in (429, 503) and retry:
        time.sleep(_retry_after(r))
        return call(tool, args, retry=False)
    try:
        body = r.json()
    except ValueError:
        body = {"message": r.text[:300]}
    if r.status_code >= 400:
        raise SellerSheetError(r.status_code, body, r.headers.get("X-Request-Id"))
    return body.get("data") or {}


def pages(tool: str, args: dict, token_arg: str, token_field: str = "nextToken"):
    """Yield each page's `data` of a live list tool. `token_arg` is the schema's name for the
    cursor (`next_token` or `pagination_token`)."""
    token = None
    while True:
        data = call(tool, {**args, token_arg: token} if token else args)
        yield data
        token = data.get(token_field)
        if not token:
            return


def warehouse_rows(args: dict, meta: dict | None = None):
    """Yield every row of a `query_report_data` query as a dict, page by page (`limit` + `offset`).
    The query needs an `order_by` when it pages. Pass `meta={}` to receive page 1's
    `time_zone`, `stale_partitions`, `report_date` and `total_count` — show stale data on screen."""
    offset = 0
    while True:
        data = call("query_report_data", {**args, "offset": offset})
        if meta is not None and offset == 0:
            meta.update({k: data.get(k) for k in ("time_zone", "stale_partitions", "report_date", "total_count")})
        cols = data.get("columns") or []          # 'table.column' names, in row order
        for row in data.get("rows") or []:
            yield dict(zip(cols, row)) if isinstance(row, list) else row
        offset = data.get("next_offset")
        if not data.get("truncated") or offset is None:
            return
```

## TypeScript (`sellersheetClient.ts`, Node 18+ or a browser)

```ts
const BASE = "https://api.sellersheetai.com/api/v1";
const MIN_GAP_MS = 800; // ≤ 13 calls per 10 s from one address
let lastCall = 0;

export class SellerSheetError extends Error {
  constructor(public status: number, public body: any, public requestId: string | null) {
    super(`${status} ${body?.error_code ?? ""}: ${body?.notification?.message ?? body?.message ?? ""} (request ${requestId})`);
  }
  get errorCode(): string | undefined { return this.body?.error_code; }
  get humanAction(): string { return this.body?.human_action ?? ""; }
}

function key(): string {
  // Node: process.env; a browser page: the key the person typed, kept in sessionStorage.
  const k = typeof process !== "undefined" ? process.env.SELLERSHEET_API_KEY
    : sessionStorage.getItem("SELLERSHEET_API_KEY");
  if (!k) throw new Error("Set SELLERSHEET_API_KEY (a SellerSheet API key)");
  return k;
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export async function call<T = any>(tool: string, args: object = {}, retry = true): Promise<T> {
  const wait = MIN_GAP_MS - (Date.now() - lastCall);
  if (wait > 0) await sleep(wait);
  lastCall = Date.now();
  const r = await fetch(`${BASE}/tools/${tool}`, {
    method: "POST",
    headers: { Authorization: `Bearer ${key()}`, "Content-Type": "application/json" },
    body: JSON.stringify(args),
  });
  if ((r.status === 429 || r.status === 503) && retry) {
    const s = Number(r.headers.get("Retry-After"));
    await sleep((Number.isFinite(s) && s > 0 ? Math.min(s, 60) : 5) * 1000);
    return call<T>(tool, args, false);
  }
  const body = await r.json().catch(async () => ({ message: (await r.text()).slice(0, 300) }));
  if (!r.ok) throw new SellerSheetError(r.status, body, r.headers.get("X-Request-Id"));
  return (body.data ?? {}) as T;
}

export async function* pages(tool: string, args: object, tokenArg: string, tokenField = "nextToken") {
  let token: string | undefined;
  do {
    const data: any = await call(tool, token ? { ...args, [tokenArg]: token } : args);
    yield data;
    token = data?.[tokenField];
  } while (token);
}
```

## Notes

- **Calls run one after another.** The gap keeps a single process under the edge limit; several
  processes or browser tabs share the organization's windows, so keep one worker per job.
- **Only `429` and `503` are retried, once.** Every other 4xx is a decision for a person: show
  `notification.message`, and `human_action` when it is not empty.
- **Types from the schema.** `openapi.json` (OpenAPI 3.1) generates request types for any
  language; `?toolset=` cuts it to the tools the project uses.
- **Tests run on fixtures.** Save one real response per tool (sanitized: no real store, SKU or
  order ids) and test the code against it; call the live API only in the verify step.
