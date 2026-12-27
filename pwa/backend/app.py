"""FastAPI server for the HKEX Share Buyback Monitor iPhone PWA."""

from __future__ import annotations

import hashlib
import hmac
import html
import os
from pathlib import Path
from typing import Dict, Optional, Tuple
import time
from urllib.parse import parse_qs, quote

from fastapi import FastAPI, HTTPException, Query, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, HTMLResponse, JSONResponse, Response
from fastapi.staticfiles import StaticFiles

import buyback_engine as eng

app = FastAPI(title="港股回購監察 API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET"],
    allow_headers=["*"],
)

COOKIE_NAME = "gemcodex_auth"
TOKEN_CONTEXT = b"gemcodex-private-v1"
COOKIE_MAX_AGE = 31536000


def _sha256_bytes(val: str) -> bytes:
    return hashlib.sha256(val.encode("utf-8")).digest()


def _safe_equal(a: str, b: str) -> bool:
    return hmac.compare_digest(_sha256_bytes(a), _sha256_bytes(b))


def _compute_token(password: str) -> str:
    return hmac.new(password.encode("utf-8"), TOKEN_CONTEXT, hashlib.sha256).hexdigest()


def _sanitize_next(raw: Optional[str]) -> str:
    if not raw or not isinstance(raw, str):
        return "/"
    if not raw.startswith("/") or raw.startswith("//") or raw.startswith("/\\") or raw.startswith("/__auth"):
        return "/"
    return raw


def _is_https(request: Request) -> bool:
    return (
        request.url.scheme == "https"
        or request.headers.get("x-forwarded-proto", "").lower() == "https"
    )


def _render_shell(title: str, body: str) -> str:
    return f"""<!DOCTYPE html>
<html lang="zh-Hant-HK">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
  <title>{html.escape(title)}</title>
  <meta name="apple-mobile-web-app-capable" content="yes" />
  <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent" />
  <meta name="apple-mobile-web-app-title" content="港股回購" />
  <meta name="theme-color" content="#1F4E78" />
  <meta name="robots" content="noindex, nofollow" />
  <link rel="manifest" href="/manifest.json" />
  <link rel="apple-touch-icon" href="/icon.svg" />
  <link rel="icon" type="image/svg+xml" href="/icon.svg" />
  <style>
    :root {{ color-scheme: dark; }}
    * {{ box-sizing: border-box; }}
    body {{
      margin: 0;
      min-height: 100dvh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: max(20px, env(safe-area-inset-top)) 20px max(24px, env(safe-area-inset-bottom));
      background: radial-gradient(circle at top, #1F4E78 0%, #0A1929 68%);
      color: #f1f5f9;
      font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "PingFang HK", "Noto Sans TC", sans-serif;
    }}
    .card {{
      width: 100%;
      max-width: 400px;
      background: rgba(14, 34, 58, 0.94);
      border: 1px solid rgba(148, 163, 184, 0.24);
      border-radius: 20px;
      padding: 28px 24px;
      box-shadow: 0 24px 48px rgba(0, 0, 0, 0.45);
    }}
    .badge {{
      display: inline-block;
      padding: 4px 10px;
      border-radius: 999px;
      background: rgba(246, 211, 101, 0.16);
      color: #F6D365;
      font-size: 12px;
      font-weight: 600;
      margin-bottom: 12px;
    }}
    h1 {{ margin: 0 0 8px; font-size: 22px; line-height: 1.3; }}
    p {{ margin: 0 0 18px; font-size: 14px; line-height: 1.55; color: #cbd5e1; }}
    .err {{
      margin: 0 0 14px;
      padding: 10px 12px;
      border-radius: 10px;
      background: rgba(239, 68, 68, 0.18);
      border: 1px solid rgba(248, 113, 113, 0.45);
      color: #fecaca;
      font-size: 13.5px;
    }}
    label {{ display: block; margin-bottom: 6px; font-size: 13px; color: #94a3b8; }}
    input[type="password"], input[type="url"] {{
      width: 100%;
      padding: 13px 14px;
      border-radius: 12px;
      border: 1px solid rgba(148, 163, 184, 0.35);
      background: #091524;
      color: #ffffff;
      font-size: 16px;
      outline: none;
      margin-bottom: 16px;
    }}
    input[type="password"]:focus, input[type="url"]:focus {{
      border-color: #F6D365;
      box-shadow: 0 0 0 3px rgba(246, 211, 101, 0.2);
    }}
    button, .btn-secondary {{
      width: 100%;
      display: inline-block;
      text-align: center;
      text-decoration: none;
      padding: 13px 16px;
      border: 0;
      border-radius: 12px;
      font-size: 15.5px;
      font-weight: 600;
      cursor: pointer;
    }}
    button {{ background: linear-gradient(135deg, #1F4E78, #2563eb); color: #ffffff; }}
    .btn-secondary {{
      margin-top: 10px;
      background: rgba(148, 163, 184, 0.15);
      color: #e2e8f0;
      border: 1px solid rgba(148, 163, 184, 0.25);
      font-size: 14px;
    }}
    code {{ padding: 2px 6px; border-radius: 6px; background: rgba(148, 163, 184, 0.18); font-size: 13px; }}
  </style>
</head>
<body>
  <main class="card">{body}</main>
</body>
</html>"""


def _render_login_html(next_path: str, error_msg: str = "") -> str:
    safe_next = _sanitize_next(next_path)
    err_html = f'<div class="err">{html.escape(error_msg)}</div>' if error_msg else ""
    return _render_shell(
        "私人驗證｜港股回購監察",
        f"""
        <span class="badge">Private Access</span>
        <h1>港股回購監察</h1>
        <p>此監察 App 已設為私人瀏覽。請輸入你的存取密碼以於此裝置解鎖。</p>
        {err_html}
        <form method="post" action="/__auth/login">
          <input type="hidden" name="next" value="{html.escape(safe_next, quote=True)}" />
          <label for="access-pw">私人存取密碼</label>
          <input id="access-pw" type="password" name="password" autocomplete="current-password" placeholder="輸入私人存取密碼" required autofocus />
          <button type="submit">解鎖進入（記住此 iPhone 一年）</button>
        </form>
        """,
    )


def _render_missing_env_html() -> str:
    return _render_shell(
        "尚未設定存取密碼｜港股回購監察",
        """
        <span class="badge">503 未完成設定</span>
        <h1>尚未設定私人存取密碼</h1>
        <p>為確保回購數據與即時估值不會對外公開，系統於設定密碼前已自動鎖定存取。</p>
        <p>請於 Vercel 專案 <strong>Settings → Environment Variables</strong> 新增 <code>ACCESS_PASSWORD</code>，設定你自訂的密碼後按 <strong>Redeploy</strong> 即可啟用。</p>
        """,
    )


def _render_models_linker_html() -> str:
    return _render_shell(
        "設定股票研究模型總控台連結",
        """
        <span class="badge">App 互通設定</span>
        <h1>連結私人「股票研究模型總控台」</h1>
        <p>貼上你部署好的私人 <code>stock-research-models</code> Vercel 網址，之後點擊「模型庫 ↗」便會自動跳轉。</p>
        <form id="linker-form">
          <label for="models-url">股票研究模型總控台 Vercel 網址</label>
          <input id="models-url" type="url" placeholder="https://your-models-app.vercel.app" required />
          <button type="submit">儲存並開啟股票研究模型</button>
        </form>
        <a class="btn-secondary" href="/">返回港股回購監察</a>
        <script>
          (function () {
            var KEY = "gemcodex_models_url";
            var params = new URLSearchParams(window.location.search);
            var edit = params.get("edit") === "1";
            var saved = "";
            try { saved = localStorage.getItem(KEY) || ""; } catch (e) {}
            var input = document.getElementById("models-url");
            if (saved) input.value = saved;
            if (!edit && saved && /^https?:\\/\\//i.test(saved)) {
              window.location.replace(saved);
              return;
            }
            document.getElementById("linker-form").addEventListener("submit", function (ev) {
              ev.preventDefault();
              var val = (input.value || "").trim();
              if (!/^https?:\\/\\//i.test(val)) {
                alert("請輸入以 https:// 開頭的完整網址");
                return;
              }
              try { localStorage.setItem(KEY, val); } catch (e) {}
              window.location.href = val;
            });
          })();
        </script>
        """,
    )


def _handle_go_models() -> Response:
    configured = os.environ.get("MODELS_APP_URL", "").strip()
    if configured and configured.lower().startswith(("http://", "https://")):
        return Response(
            status_code=302,
            headers={"Location": configured, "Cache-Control": "private, no-store"},
        )
    return HTMLResponse(
        content=_render_models_linker_html(),
        status_code=200,
        headers={"Cache-Control": "private, no-store"},
    )


@app.middleware("http")
async def private_access_middleware(request: Request, call_next):
    path = request.url.path
    if path in ("/manifest.json", "/icon.svg"):
        return await call_next(request)

    is_https = _is_https(request)

    if path == "/__auth/logout":
        resp = Response(
            status_code=303,
            headers={"Location": "/", "Cache-Control": "private, no-store"},
        )
        resp.set_cookie(
            key=COOKIE_NAME,
            value="",
            max_age=0,
            path="/",
            httponly=True,
            samesite="lax",
            secure=is_https,
        )
        return resp

    access_pw = os.environ.get("ACCESS_PASSWORD", "")
    if not access_pw:
        if os.environ.get("VERCEL"):
            return HTMLResponse(
                content=_render_missing_env_html(),
                status_code=503,
                headers={"Cache-Control": "private, no-store"},
            )
        if path == "/go/models":
            return _handle_go_models()
        return await call_next(request)

    expected_token = _compute_token(access_pw)

    if path == "/__auth/login":
        if request.method != "POST":
            return Response(
                status_code=303,
                headers={"Location": "/", "Cache-Control": "private, no-store"},
            )
        raw_body = (await request.body()).decode("utf-8", errors="replace")
        form = parse_qs(raw_body, keep_blank_values=True)
        submitted = (form.get("password") or [""])[0]
        safe_next = _sanitize_next((form.get("next") or ["/"])[0])
        if _safe_equal(submitted, access_pw):
            resp = Response(
                status_code=303,
                headers={"Location": safe_next, "Cache-Control": "private, no-store"},
            )
            resp.set_cookie(
                key=COOKIE_NAME,
                value=expected_token,
                max_age=COOKIE_MAX_AGE,
                path="/",
                httponly=True,
                samesite="lax",
                secure=is_https,
            )
            return resp
        return HTMLResponse(
            content=_render_login_html(safe_next, "密碼不正確，請重新輸入。"),
            status_code=401,
            headers={"Cache-Control": "private, no-store"},
        )

    cookie_val = request.cookies.get(COOKIE_NAME, "")
    if cookie_val and _safe_equal(cookie_val, expected_token):
        if path == "/go/models":
            return _handle_go_models()
        resp = await call_next(request)
        resp.headers["Cache-Control"] = "private, no-store"
        return resp

    if path.startswith("/api/") or path.endswith(".json"):
        return JSONResponse(
            content={"detail": "Unauthorized"},
            status_code=401,
            headers={"Cache-Control": "private, no-store"},
        )

    next_target = path + (f"?{request.url.query}" if request.url.query else "")
    return HTMLResponse(
        content=_render_login_html(next_target),
        status_code=401,
        headers={"Cache-Control": "private, no-store"},
    )


# Short TTL report cache so repeated tabs/downloads don't re-hit HKEXnews unnecessarily
_REPORT_CACHE: Dict[str, Tuple[float, eng.BuybackReportResult]] = {}
REPORT_CACHE_TTL = 600


def _get_cached_report(publish_date: Optional[str]) -> eng.BuybackReportResult:
    key = publish_date or "__latest__"
    now = time.time()
    hit = _REPORT_CACHE.get(key)
    if hit and (now - hit[0]) < REPORT_CACHE_TTL:
        return hit[1]
    report = eng.fetch_and_analyze_report(publish_date)
    _REPORT_CACHE[report.publish_date] = (now, report)
    if not publish_date:
        _REPORT_CACHE["__latest__"] = (now, report)
    return report


@app.get("/api/health")
def health() -> Dict[str, str]:
    return {"status": "ok", "hkt_today": eng.hkt_today().isoformat()}


@app.get("/api/dates")
def get_available_dates(limit: int = Query(default=12, ge=1, le=25)) -> JSONResponse:
    dates = eng.find_available_publish_dates(limit=limit)
    return JSONResponse({"dates": dates, "hkt_today": eng.hkt_today().isoformat()})


@app.get("/api/report")
def get_report(date: Optional[str] = Query(default=None)) -> JSONResponse:
    try:
        report = _get_cached_report(date)
        return JSONResponse(report.to_api_dict())
    except FileNotFoundError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@app.get("/api/export/xlsx")
def export_xlsx(
    date: Optional[str] = Query(default=None),
    price_decimals: int = Query(default=2, ge=2, le=4),
) -> Response:
    try:
        report = _get_cached_report(date)
        xlsx_bytes = eng.export_analysis_xlsx(report, price_decimals=price_decimals)
        encoded = quote(report.xlsx_filename)
        return Response(
            content=xlsx_bytes,
            media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            headers={
                "Content-Disposition": f"attachment; filename=\"HKEX_Buyback_{report.publish_date}.xlsx\"; filename*=UTF-8''{encoded}",
                "Cache-Control": "private, no-store",
            },
        )
    except FileNotFoundError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@app.get("/api/export/xls")
def export_raw_xls(date: Optional[str] = Query(default=None)) -> Response:
    try:
        report = _get_cached_report(date)
        encoded = quote(report.xls_filename)
        return Response(
            content=report.raw_bytes,
            media_type="application/vnd.ms-excel",
            headers={
                "Content-Disposition": f"attachment; filename=\"SRRPT{report.publish_date.replace('-', '')}.xls\"; filename*=UTF-8''{encoded}",
                "Cache-Control": "private, no-store",
            },
        )
    except FileNotFoundError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


PUBLIC_DIR = Path(__file__).resolve().parents[1] / "public"
DATA_DIR = PUBLIC_DIR / "data"


def _serve_data_json(filename: str) -> Response:
    path = (DATA_DIR / filename).resolve()
    try:
        path.relative_to(DATA_DIR.resolve())
    except ValueError as exc:
        raise HTTPException(status_code=400, detail="Invalid data file path.") from exc
    if not path.is_file():
        raise HTTPException(status_code=404, detail=f"找不到數據檔：{filename}")
    return FileResponse(path, media_type="application/json; charset=utf-8")


@app.get("/api/history/index")
def get_history_index() -> Response:
    return _serve_data_json("history_index.json")


@app.get("/api/history/{year}")
def get_history_year(year: int) -> Response:
    if year < 2024 or year > 2100:
        raise HTTPException(status_code=400, detail="年份參數須介乎 2024 至 2100。")
    return _serve_data_json(f"history_{year}.json")


@app.get("/api/companies")
def get_companies_summary() -> Response:
    return _serve_data_json("companies_summary.json")


@app.get("/api/changes")
def get_daily_changes() -> Response:
    return _serve_data_json("daily_changes.json")


@app.get("/api/financials")
def get_financials_5y() -> Response:
    return _serve_data_json("financials_5y.json")


@app.get("/api/qa-outliers")
def get_qa_outliers() -> Response:
    return _serve_data_json("qa_outliers.json")


if PUBLIC_DIR.exists():
    @app.get("/")
    def index_page() -> FileResponse:
        return FileResponse(PUBLIC_DIR / "index.html")

    app.mount("/", StaticFiles(directory=str(PUBLIC_DIR), html=True), name="public")


if __name__ == "__main__":
    import uvicorn

    port = int(os.environ.get("PORT", "8787"))
    uvicorn.run("app:app", host="0.0.0.0", port=port, reload=False)
