# Reads the agent secret that the Jenkins Controller created for node "fa23-bse-019-linux"
# and saves it as AGENT_SECRET in jenkins/.env, so the agent container can connect.
# Run once, after the controller is up:   powershell -ExecutionPolicy Bypass -File .\get-agent-secret.ps1
$ErrorActionPreference = 'Stop'
$envFile = Join-Path $PSScriptRoot '.env'
$lines = Get-Content $envFile
$vars = @{}
foreach ($l in $lines) { if ($l -match '^\s*([^#=]+?)\s*=(.*)$') { $vars[$matches[1]] = $matches[2].Trim() } }

$pair = "$($vars['JENKINS_ADMIN_ID']):$($vars['JENKINS_ADMIN_PASSWORD'])"
$auth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$url  = 'http://localhost:8081/computer/fa23-bse-019-linux/jenkins-agent.jnlp'
$resp = Invoke-WebRequest -UseBasicParsing -Uri $url -Headers @{ Authorization = "Basic $auth" }
$text = if ($resp.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($resp.Content) } else { [string]$resp.Content }
$xml  = [xml]$text
$secret = @($xml.jnlp.'application-desc'.argument)[0]
if (-not $secret) { throw 'Could not read the agent secret from Jenkins.' }

$out = foreach ($l in $lines) { if ($l -match '^AGENT_SECRET=') { "AGENT_SECRET=$secret" } else { $l } }
[IO.File]::WriteAllLines($envFile, [string[]]$out, (New-Object Text.UTF8Encoding($false)))
Write-Host "Agent secret saved in jenkins\.env (AGENT_SECRET=$($secret.Substring(0,8))...)"
