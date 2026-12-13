# STEP 2 - terminal evidence for Task 3 and Task 5 (run after the builds)
. "$PSScriptRoot\lib.ps1"
Start-Transcript -Path (Join-Path $LogDir 'evidence.log') -Force | Out-Null
$c = 'fa23-bse-019-jenkins-controller'; $a = 'fa23-bse-019-jenkins-agent'

Clear-Host
Title 'Controller and Agent run in separate containers'
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
Title 'Volumes and network'
docker volume ls --filter name=fa23-bse-019
docker network ls --filter name=fa23-bse-019
Title 'CPU and memory limits'
docker inspect --format '{{.Name}}  NanoCPUs={{.HostConfig.NanoCpus}} (CPUs x 1e9)  Memory={{.HostConfig.Memory}} bytes' $c $a
Title 'Mounts'
docker inspect --format '{{.Name}} -> {{range .Mounts}}{{.Name}}{{.Source}} : {{.Destination}}   {{end}}' $c $a
Save-Shot '20-docker-containers-volumes-limits'

Clear-Host
Title 'Agent workspace (inside the agent container)'
docker exec $a ls -la /home/jenkins/agent/workspace
docker exec $a ls -la /home/jenkins/agent/workspace/fa23-bse-019-assignment-pipeline
Title 'Latest test-report.json in the agent workspace'
docker exec $a cat /home/jenkins/agent/workspace/fa23-bse-019-assignment-pipeline/test-report.json
Save-Shot '21-agent-workspace'

Clear-Host
Title 'Build history and archived artifacts kept by the Controller (jenkins-home volume)'
docker exec $c ls -la /var/jenkins_home/jobs/fa23-bse-019-assignment-pipeline/builds
docker exec $c sh -c 'for b in /var/jenkins_home/jobs/fa23-bse-019-assignment-pipeline/builds/[0-9]*; do echo "$b/archive:"; ls $b/archive; done'
Save-Shot '22-controller-build-history'

Clear-Host
Title 'Docker resource monitoring (docker stats)'
docker stats --no-stream $c $a
Save-Shot '23-docker-stats'
Stop-Transcript | Out-Null
Write-Host ''
Write-Host 'EVIDENCE FINISHED. Go back to Claude.' -ForegroundColor Green
