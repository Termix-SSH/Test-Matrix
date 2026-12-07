# Windows: tells the Lab where this target is, then waits until the Lab says
# done or 90 minutes pass. Env: LAB_URL, LAB_RUN, LAB_TOKEN, TARGET,
# TARGET_SHELL, LAB_PASSWORD.
$ErrorActionPreference = "Stop"
$os = (Get-CimInstance Win32_OperatingSystem)
$body = @{
  run      = $env:LAB_RUN
  token    = $env:LAB_TOKEN
  target   = $env:TARGET
  os       = "$($os.Caption) $($os.Version)"
  arch     = $env:PROCESSOR_ARCHITECTURE
  shell    = $env:TARGET_SHELL
  port     = 22
  user     = "labuser"
  password = $env:LAB_PASSWORD
  tree     = "C:\fixture"
  sudo     = "none"
  runner   = $env:RUNNER_NAME
  job      = "$env:GITHUB_SERVER_URL/$env:GITHUB_REPOSITORY/actions/runs/$env:GITHUB_RUN_ID"
} | ConvertTo-Json -Compress

function Send($path, $json) {
  Invoke-RestMethod -Method Post -Uri "$env:LAB_URL/$path" -ContentType "application/json" `
    -Body $json -TimeoutSec 20
}

$registered = $false
for ($i = 0; $i -lt 30; $i++) {
  try {
    $answer = Send "register" $body
    if ($answer.ok) { $registered = $true; break }
    Write-Host "register: $($answer | ConvertTo-Json -Compress)"
  } catch {
    Write-Host "register: $($_.Exception.Message)"
  }
  Start-Sleep 10
}
if (-not $registered) { Write-Host "::error::the Lab never took the registration"; exit 1 }
Write-Host "registered $env:TARGET ($($os.Caption)) with the Lab"

$poll = @{ run = $env:LAB_RUN; token = $env:LAB_TOKEN; target = $env:TARGET } | ConvertTo-Json -Compress
$deadline = (Get-Date).AddMinutes(90)
while ((Get-Date) -lt $deadline) {
  Start-Sleep 20
  try { $state = (Send "poll" $poll).state } catch { $state = "unreachable" }
  if ($state -eq "done" -or $state -eq "gone") { Write-Host "the Lab says $state"; exit 0 }
}
Write-Host "90 minutes passed, stopping"
