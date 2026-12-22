# ROEYA backend launcher

Double-click `start_roeya.bat` to start the existing Flask backend on port 5000. Double-click `status_roeya.bat` to show the process, bound API port, and readiness of each local or hosted model. Double-click `stop_roeya.bat` to ask the launcher-owned process to shut down gracefully. The batch files also work from a terminal; append `--port 5017` to the start command to select another port, or set `ROEYA_LAUNCHER_NO_PAUSE=1` for automation.

The launcher uses `roeya_ai/.venv/Scripts/python.exe` and the existing installed dependencies. It does not install packages, start a model service, run a development reloader, download pretrained weights, invoke training, or edit `.env`. The Flask backend, its in-process CatBoost pipeline, the recommendation/catalog loaders and Gemini-backed interior style analysis all live in the same Python process. The single server process and cached production model loader prevent duplicate local model instances. The retained US-2025 model files are not loaded by the current price-prediction route.

At startup the launcher:

1. Refuses to start if the chosen port is occupied; it does not stop or replace whoever owns it.
2. Starts the existing Flask application in one managed process and warms its production price model using an actual prediction, the recommendation/image routes, and available derived visual-catalog retrieval.
3. Reports hosted style analysis as UNVERIFIED until separately approved live verification. Startup does not load discontinued classifier weights or silently add a billable style-analysis request.
4. If configured, verifies Gemini text and vision inference and Cloudflare FLUX image generation against their hosted APIs. Gemini Vision gets a newly generated synthetic geometric image held in memory. No furniture photos or local user data are sent by startup. These checks consume remote API/quota and may incur charges.
5. Exposes the backend as `READY` only when every configured model check passes. Missing models or unreachable hosted providers show as `BLOCKED` and leave the HTTP API running as `DEGRADED` so its available routes can still be used. Hosted checks can be disabled with the diagnostic-only `--no-remote` flag; then the hosted providers remain `UNVERIFIED`, never `READY`.

Style analysis uses the existing Gemini API key and configured vision model with eight curated styles. Local classifier weights, torch, transformers and timm are no longer required by the application. Original research/training resources are preserved. Missing hosted configuration is reported honestly; no fallback style or confidence score is fabricated.

Startup output is also appended to `runtime/launcher.log`; each managed run gets `runtime/<run-id>/stdout.log`, `stderr.log`, and `state.json`. Logs redact configured provider secrets and omit provider exception payloads. Runtime files are git-ignored. The launcher stores a unique per-run control token locally and compares a Windows process creation timestamp before status/stop operations. Shutdown only requests graceful stop from that authenticated instance. It never kills processes by executable name or port, and it will refuse to signal a process whose identity cannot be verified.

The hosted Gemini/Cloudflare calls are inference readiness probes, not health-only pings. They run once at startup, not each time `status_roeya.bat` is used. Starting while an owned server is already running reuses that server and its loaded models.
