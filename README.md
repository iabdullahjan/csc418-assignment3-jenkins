# Assignment Submission Portal – Jenkins CI (DevOps Assignment 3, CSC418)

**Student:** Mian Abdullah Jan – **FA23-BSE-019**  
**Course:** CSC418 DevOps for Cloud Computing – Assignment 3: *Jenkins Pipeline Automation and Controller-Agent Architecture*

This project reuses my Lab Midterm **Assignment Submission Portal** ([csc418-lab-midterm](https://github.com/iabdullahjan/csc418-lab-midterm), Flask + pytest) and replaces the
GitHub Actions workflow with a **Jenkins** CI pipeline. Jenkins runs in Docker as two containers:
a **Controller** that only schedules work (0 executors) and an **Agent** that runs every build.
After every build (passed *or* failed) the agent sends a JSON test report to a small Flask
**report receiver** running on my own computer, outside Docker.

```
 GitHub repo ──(SCM polling every minute)──► Jenkins Controller  (container fa23-bse-019-jenkins-controller)
                                               │  jobs, queue, scheduling, build history, artifacts
                                               │  built-in executors = 0
                                               ▼  (WebSocket connection)
                                             Jenkins Agent       (container fa23-bse-019-jenkins-agent)
                                               │  node/label fa23-bse-019-linux, 1 executor
                                               │  checkout → env check → install → test → report → archive
                                               ▼
                       http://host.docker.internal:5001/report
                                               ▼
                                Flask report receiver on my PC (port 5001, outside Docker)
                                saves received-reports/test-report.json
```

## Project structure

| File / folder | Purpose |
|---|---|
| `app.py`, `templates/index.html` | The portal (name, registration number, assignment title, submission URL; validation; saves to `submissions.json`; lists saved submissions) |
| `tests/test_portal.py` | The 3 required pytest test cases (valid submission saved, missing registration number rejected, invalid URL rejected and not saved) |
| `ci/make_report.py` | Turns pytest's JUnit XML into `test-report.json` (job, build number, agent, commit, each test, passed/failed counts, overall status) |
| `Jenkinsfile` | The Jenkins pipeline (7 stages, runs on the agent, SCM polling trigger) |
| `receiver/receiver.py` | Local Flask report receiver, `0.0.0.0:5001`, `POST /report` |
| `jenkins/docker-compose.yml` | Controller + Agent containers, CPU/memory limits, volumes, network |
| `jenkins/controller/` | Controller image (Jenkins LTS + plugins) and `casc/jenkins.yaml` (Configuration as Code) |
| `jenkins/agent/Dockerfile` | Agent image (Jenkins inbound agent + Python 3 + curl) |
| `jenkins/get-agent-secret.ps1` | Copies the agent's connection secret from the controller into `jenkins/.env` |
| `start-portal.bat`, `start-receiver.bat` | Double-click to run the portal / the receiver on Windows |

## Resource names (based on my registration number)

| Component | Name |
|---|---|
| Jenkins Controller container | `fa23-bse-019-jenkins-controller` |
| Jenkins Agent container | `fa23-bse-019-jenkins-agent` |
| Jenkins Agent node name | `fa23-bse-019-linux` |
| Jenkins Agent label | `fa23-bse-019-linux` |
| Jenkins Pipeline job | `fa23-bse-019-assignment-pipeline` |
| Controller volume | `fa23-bse-019-jenkins-home` |
| Agent workspace volume | `fa23-bse-019-agent-workspace` |
| Docker network | `fa23-bse-019-jenkins-network` |

Resource limits: Controller **1.5 CPU / 1536 MB**, Agent **1 CPU / 1024 MB**.

## Requirements

- Windows 11 with **Docker Desktop** (WSL 2 backend) running
- **Python 3** and **Git** on the PC

## Quick start (Windows)

1. Start **Docker Desktop**.
2. Double-click **`RUN-ME-1-setup.bat`** – runs the tests, starts the receiver, pushes to GitHub, starts the Jenkins Controller and Agent.
3. Demo scripts: **`DEMO-push-defect.bat`** (breaks the URL check and pushes), **`DEMO-push-fix.bat`** (restores it and pushes), **`DEMO-stop-agent.bat`** / **`DEMO-start-agent.bat`** (queue demo).
4. After the builds, double-click **`RUN-ME-2-evidence.bat`** – prints `docker ps`, volumes, network, limits, the agent workspace, build history and `docker stats`, and saves screenshots in `evidence\`.

The sections below explain each part step by step.

## 1. Run the portal and the tests on your own PC (Task 1)

```powershell
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
.venv\Scripts\python -m pytest -v        # 3 tests
.venv\Scripts\python app.py              # open http://localhost:5000
```
(or double-click `start-portal.bat`)

## 2. Start the report receiver (before any Jenkins build)

Double-click `start-receiver.bat`, or:
```powershell
.venv\Scripts\python receiver\receiver.py
```
It listens on `0.0.0.0:5001`. If Windows Firewall asks, allow Python on **private networks** so the
Docker containers can reach it. Open http://localhost:5001 to see all received reports.
Reports are saved in `received-reports\test-report.json` (latest) and `received-reports\build-<n>.json`.

## 3. Start Jenkins (Controller + Agent)

```powershell
cd jenkins
copy .env.example .env        # then edit .env and set your own JENKINS_ADMIN_PASSWORD
docker compose up -d --build controller
```
Wait about a minute, then open http://localhost:8080 and log in with the admin ID and password from `.env`.
Jenkins is configured automatically from `controller/casc/jenkins.yaml` (Configuration as Code):

- built-in node: **0 executors**
- agent node **fa23-bse-019-linux** (label `fa23-bse-019-linux`, 1 executor, workspace `/home/jenkins/agent`)
- pipeline job **fa23-bse-019-assignment-pipeline** (Pipeline script from SCM → this repo → `Jenkinsfile`, SCM polling every minute)

Connect the agent:
```powershell
powershell -ExecutionPolicy Bypass -File .\get-agent-secret.ps1   # writes AGENT_SECRET into .env
docker compose up -d --build agent
```
The node page *Manage Jenkins → Nodes → fa23-bse-019-linux* should now show the agent as connected.

## 4. The pipeline (Jenkinsfile)

| Stage | What it does |
|---|---|
| Checkout | `checkout scm` – gets the exact commit that triggered the build |
| Environment Check | Prints job name, build number, agent name, container, workspace, commit |
| Install Dependencies | Creates a virtual environment and installs `requirements.txt` |
| Test | `pytest -v --junitxml=results.xml` inside `catchError` – a failing test marks the stage **and the build FAILED**, but the next stages still run |
| Generate Report | `ci/make_report.py` → `test-report.json` with the real results |
| Archive Artifacts | `junit` test results + `archiveArtifacts` (`test-report.json`, `results.xml`, `pytest-output.txt`, `environment.txt`) |
| Send Report | `curl POST` the JSON to `http://host.docker.internal:5001/report` |

**Automatic triggering:** Jenkins SCM polling (`pollSCM('* * * * *')`) checks GitHub every minute and
starts a build when a new commit is pushed. No public URL or tunnel is needed.

## 5. Useful demo commands

```powershell
docker ps                                                     # both containers running
docker stats fa23-bse-019-jenkins-controller fa23-bse-019-jenkins-agent   # CPU / memory usage
docker exec fa23-bse-019-jenkins-agent ls -la /home/jenkins/agent/workspace/fa23-bse-019-assignment-pipeline
docker stop fa23-bse-019-jenkins-agent       # agent offline → new builds wait in the queue
docker start fa23-bse-019-jenkins-agent      # agent reconnects → queued build runs
```

## 6. Passing / failing / fixed demonstration

1. Push the working code → build **SUCCESS**, receiver gets a **PASSED** report.
2. Introduce a defect in `validate()` in `app.py` (the URL check is turned off) and push (`DEMO-push-defect.bat`) → the invalid-URL tests fail → build **FAILURE**, receiver still gets a **FAILED** report.
3. Restore the URL check and push (`DEMO-push-fix.bat`) → build **SUCCESS** again and an updated **PASSED** report.
