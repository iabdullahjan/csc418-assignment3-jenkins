# Demo actions for Task 5 and Task 6. Usage: demo.ps1 <defect|fix|stop-agent|start-agent>
param([string]$action)
. "$PSScriptRoot\lib.ps1"
Set-Location $ProjectDir
$agent = 'fa23-bse-019-jenkins-agent'
$good  = '    if form["url"] and not is_valid_url(form["url"]):'
$bad   = '    if False:  # DEFECT: URL check turned off'
switch ($action) {
  'defect' {
    Title 'Introduce a defect in the URL validation and push (Task 6)'
    (Get-Content app.py -Raw).Replace($good, $bad) | Set-Content app.py -NoNewline
    git --no-pager diff
    git commit -am "Demo: introduce defect - URL check turned off"
    git push
    git log --oneline -3
    Save-Shot '30-push-defect'
  }
  'fix' {
    Title 'Fix the defect and push (Task 6)'
    (Get-Content app.py -Raw).Replace($bad, $good) | Set-Content app.py -NoNewline
    git --no-pager diff
    git commit -am "Demo: fix defect - restore URL check"
    git push
    git log --oneline -3
    Save-Shot '31-push-fix'
  }
  'stop-agent' {
    Title 'Stop the Jenkins Agent, Controller keeps running (Task 5)'
    docker stop $agent
    docker ps -a --format 'table {{.Names}}\t{{.Status}}'
    Save-Shot '24-agent-stopped'
  }
  'start-agent' {
    Title 'Restart the Jenkins Agent (Task 5)'
    docker start $agent
    Start-Sleep 10
    docker ps -a --format 'table {{.Names}}\t{{.Status}}'
    docker logs --tail 8 $agent
    Save-Shot '26-agent-restarted'
  }
}
Write-Host ''
Write-Host 'DONE. Go back to Claude.' -ForegroundColor Green
