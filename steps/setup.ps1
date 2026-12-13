# STEP 1 - one-time setup for DevOps Assignment 3 (FA23-BSE-019)
# 1. checks the tools  2. starts the report receiver  3. pushes the project to a new GitHub repo
# 4. starts the Jenkins Controller and Agent containers
. "$PSScriptRoot\lib.ps1"
Start-Transcript -Path (Join-Path $LogDir 'setup.log') -Force | Out-Null
Set-Location $ProjectDir
$ErrorActionPreference = 'Continue'
$env:PATH = "$env:LOCALAPPDATA\Python\bin;$env:PATH"
$ghUser = 'iabdullahjan'
$repo = "$ghUser/csc418-assignment3-jenkins"

Title 'Tool versions'
docker version --format 'Docker client {{.Client.Version}} / engine {{.Server.Version}}'
docker compose version
python --version
git --version
gh --version | Select-Object -First 1
gh auth status

Title 'Run the tests locally (Task 1)'
if (-not (Test-Path '.venv\Scripts\python.exe')) { python -m venv .venv }
& .venv\Scripts\python.exe -m pip install --quiet --disable-pip-version-check -r requirements.txt
& .venv\Scripts\python.exe -m pytest -v
Save-Shot '01-local-tests-pass'

Title 'Start the local report receiver (new window, port 5001)'
if (Get-NetTCPConnection -LocalPort 5001 -State Listen -ErrorAction SilentlyContinue) { Write-Host 'Receiver is already running on port 5001.' }
else { Start-Process -FilePath (Join-Path $ProjectDir 'start-receiver.bat') -WorkingDirectory $ProjectDir }
Start-Sleep 5

Title 'Create the GitHub repository and push (Task 2)'
# Use the iabdullahjan GitHub account (this laptop can have more than one account in the GitHub CLI)
gh auth switch -h github.com -u $ghUser 2>$null
$active = (gh api user --jq .login 2>$null)
if ($active -ne $ghUser) {
    Write-Host "GitHub CLI is not signed in as $ghUser. A browser login will start - sign in as $ghUser." -ForegroundColor Yellow
    gh auth login -h github.com -p https -w
}
gh auth setup-git
if (-not (Test-Path '.git')) {
    git init -b main
    git config user.name 'iabdullahjan'
    git config user.email 'aj294078@gmail.com'
    git add app.py templates tests pytest.ini requirements.txt .gitattributes .gitignore
    git commit -m "Add Assignment Submission Portal and tests from the Lab Midterm"
    git add ci receiver start-receiver.bat
    git commit -m "Add JSON report script and Flask report receiver on port 5001"
    git add jenkins
    git commit -m "Add Jenkins Controller and Agent Docker setup with Configuration as Code"
    git add Jenkinsfile
    git commit -m "Add Jenkinsfile with 7-stage CI pipeline"
    git add -A
    git commit -m "Add README and helper scripts"
}
if (git status --porcelain) { git add -A; git commit -m "Run the Jenkins Controller UI on host port 8081" }
git remote get-url origin 2>$null
if ($LASTEXITCODE -ne 0) {
    gh repo create $repo --public --description "DevOps Assignment 3 (CSC418) - Jenkins CI for the Assignment Submission Portal - FA23-BSE-019" --source . --remote origin --push
} else {
    git push -u origin main
}
git log --oneline
git remote -v

Title 'Start the Jenkins Controller (Task 3)'
Set-Location (Join-Path $ProjectDir 'jenkins')
if (-not (Test-Path '.env')) {
    # Create jenkins\.env (never pushed to GitHub) with the admin password
    $pwFile = 'admin-password.txt'
    if (Test-Path $pwFile) { $pw = (Get-Content $pwFile -Raw).Trim() }
    else { $pw = -join ((48..57 + 65..90 + 97..122) | Get-Random -Count 16 | ForEach-Object { [char]$_ }) }
    $envText = (Get-Content '.env.example') -replace '^JENKINS_ADMIN_PASSWORD=.*', "JENKINS_ADMIN_PASSWORD=$pw"
    [IO.File]::WriteAllLines((Join-Path (Get-Location) '.env'), [string[]]$envText, (New-Object Text.UTF8Encoding($false)))
    Write-Host 'Created jenkins\.env  (Jenkins login: fa23-bse-019-admin / password in jenkins\.env)'
}
docker compose up -d --build controller
Write-Host 'Waiting for Jenkins to start (can take 1-3 minutes)...'
$ok = $false
for ($i = 0; $i -lt 60; $i++) {
    try { $r = Invoke-WebRequest -UseBasicParsing -Uri 'http://localhost:8081/login' -TimeoutSec 5; if ($r.StatusCode -eq 200) { $ok = $true; break } } catch {}
    Start-Sleep 5
}
if (-not $ok) { Write-Host 'Jenkins did not answer. Last log lines:' -ForegroundColor Red; docker logs --tail 60 fa23-bse-019-jenkins-controller }
Start-Sleep 10

Title 'Connect the Jenkins Agent'
for ($i = 0; $i -lt 10; $i++) {
    try { & (Join-Path $PSScriptRoot '..\jenkins\get-agent-secret.ps1'); break } catch { Write-Host "  waiting for the agent node... $($_.Exception.Message)"; Start-Sleep 10 }
}
docker compose up -d --build agent
Start-Sleep 20
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
docker logs --tail 15 fa23-bse-019-jenkins-agent
Save-Shot '02-containers-running'
Stop-Transcript | Out-Null
Write-Host ''
Write-Host 'SETUP FINISHED. Keep the "Report Receiver" window open. Go back to Claude.' -ForegroundColor Green
