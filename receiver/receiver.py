"""Local report receiver (Flask).

Runs on my own Windows computer, OUTSIDE Docker, on 0.0.0.0:5001.
The Jenkins Agent container sends the JSON test report to
    http://host.docker.internal:5001/report
after every build (passed or failed). The receiver:
  1. checks that the body is JSON,
  2. saves it as received-reports/test-report.json  (always the latest),
  3. keeps a copy of every build as received-reports/build-<number>.json,
  4. prints a log line, and shows all received reports at http://localhost:5001/

Run it with:  python receiver/receiver.py   (or double-click start-receiver.bat)
"""
import json
import os
from datetime import datetime

from flask import Flask, jsonify, request

HOST = "0.0.0.0"
PORT = 5001
PROJECT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPORTS_DIR = os.path.join(PROJECT_DIR, "received-reports")
LATEST_FILE = os.path.join(REPORTS_DIR, "test-report.json")

app = Flask(__name__)


def log(message):
    print(f"[{datetime.now():%Y-%m-%d %H:%M:%S}] {message}", flush=True)


@app.post("/report")
def receive_report():
    report = request.get_json(silent=True)
    if not isinstance(report, dict):
        log(f"REJECTED report from {request.remote_addr}: body is not JSON")
        return jsonify(error="Body must be a JSON object"), 400

    os.makedirs(REPORTS_DIR, exist_ok=True)
    report["received_at"] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    text = json.dumps(report, indent=2)

    with open(LATEST_FILE, "w", encoding="utf-8") as f:
        f.write(text)
    copy_name = f"build-{report.get('build_number', 'unknown')}.json"
    with open(os.path.join(REPORTS_DIR, copy_name), "w", encoding="utf-8") as f:
        f.write(text)

    log(
        f"Report received from {request.remote_addr}: job={report.get('job_name')} "
        f"build #{report.get('build_number')} agent={report.get('agent_name')} "
        f"commit={str(report.get('commit_sha'))[:7]} "
        f"status={str(report.get('overall_status')).upper()} "
        f"passed={report.get('passed')} failed={report.get('failed')} total={report.get('total')} "
        f"-> saved received-reports/test-report.json and received-reports/{copy_name}"
    )
    return jsonify(message="Report saved", file=f"received-reports/{copy_name}"), 200


@app.get("/")
def home():
    """A simple page listing every received report (handy for screenshots)."""
    reports = []
    if os.path.isdir(REPORTS_DIR):
        for name in os.listdir(REPORTS_DIR):
            if name.startswith("build-") and name.endswith(".json"):
                with open(os.path.join(REPORTS_DIR, name), encoding="utf-8") as f:
                    reports.append(json.load(f))
    reports.sort(key=lambda r: int(r.get("build_number")) if str(r.get("build_number")).isdigit() else 0)

    rows = []
    for r in reports:
        colour = "#1a7f37" if r.get("overall_status") == "passed" else "#cf222e"
        rows.append(
            f"<tr><td>#{r.get('build_number')}</td><td>{r.get('job_name')}</td>"
            f"<td>{r.get('agent_name')}</td><td>{str(r.get('commit_sha'))[:7]}</td>"
            f"<td style='color:{colour};font-weight:bold'>{str(r.get('overall_status')).upper()}</td>"
            f"<td>{r.get('passed')}</td><td>{r.get('failed')}</td><td>{r.get('total')}</td>"
            f"<td>{r.get('received_at')}</td></tr>"
        )
    latest = ""
    if os.path.exists(LATEST_FILE):
        with open(LATEST_FILE, encoding="utf-8") as f:
            latest = f.read()
    return f"""<!doctype html><html><head><title>Report Receiver - FA23-BSE-019</title>
<style>body{{font-family:Segoe UI,Arial,sans-serif;margin:24px}}table{{border-collapse:collapse}}
td,th{{border:1px solid #ccc;padding:6px 10px}}th{{background:#f3f3f3}}pre{{background:#f6f8fa;padding:12px;border:1px solid #ddd}}</style></head>
<body><h2>Local Report Receiver - FA23-BSE-019 (port {PORT})</h2>
<p>Reports are POSTed by the Jenkins Agent to <code>http://host.docker.internal:{PORT}/report</code>
and saved in <code>{REPORTS_DIR}</code>.</p>
<table><tr><th>Build</th><th>Job</th><th>Agent</th><th>Commit</th><th>Status</th><th>Passed</th><th>Failed</th><th>Total</th><th>Received at</th></tr>
{''.join(rows) or '<tr><td colspan=9>No reports received yet.</td></tr>'}</table>
<h3>Latest report (received-reports/test-report.json)</h3><pre>{latest or 'none yet'}</pre></body></html>"""


if __name__ == "__main__":
    log(f"Report receiver listening on http://{HOST}:{PORT}/report  (Ctrl+C to stop)")
    log(f"Reports will be saved in {REPORTS_DIR}")
    app.run(host=HOST, port=PORT)
