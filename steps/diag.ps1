# Collects Docker/Jenkins diagnostics into steps\logs\diag.log
$log = Join-Path $PSScriptRoot 'logs\diag.log'
New-Item -ItemType Directory -Force -Path (Split-Path $log) | Out-Null
& {
  "=== docker ps -a ==="; docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
  "=== controller env (names only) ==="; docker exec fa23-bse-019-jenkins-controller sh -c 'env | cut -d= -f1 | sort'
  "=== casc file present? ==="; docker exec fa23-bse-019-jenkins-controller ls -la /var/jenkins_home/casc_configs
  "=== users dir ==="; docker exec fa23-bse-019-jenkins-controller sh -c 'ls -la /var/jenkins_home/users; cat /var/jenkins_home/config.xml | head -60'
  "=== controller logs (last 250) ==="; docker logs --tail 250 fa23-bse-019-jenkins-controller 2>&1
} *>&1 | Out-File -FilePath $log -Encoding utf8
Write-Host "Saved $log. Go back to Claude."
