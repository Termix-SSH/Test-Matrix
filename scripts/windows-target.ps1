# Windows runner: OpenSSH Server with labuser (administrator) on password and
# key login, the default shell given (powershell or cmd), the known file tree
# in C:\fixture. Env: TARGET, LAB_KEY, LAB_PASSWORD.
param([ValidateSet("powershell", "cmd")][string]$Shell = "powershell")
$ErrorActionPreference = "Stop"
$user = "labuser"

if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) {
  try {
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0 | Out-Null
  } catch {
    Write-Host "OpenSSH capability failed: $_"
  }
}
if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) {
  # Pinned Win32-OpenSSH release, checked against its published SHA-256.
  $arm = $env:PROCESSOR_ARCHITECTURE -eq "ARM64"
  $name = if ($arm) { "OpenSSH-ARM64-v10.4.0.0.msi" } else { "OpenSSH-Win64-v10.4.0.0.msi" }
  $sha = if ($arm) { "75fa139d8975eedb706d9180f454e2148af09d417692825f383fe00610b00e21" } else { "788d8643464a01eb63640a2fd746f9ed23d106b5a901a35f88dc8cd40e446ac9" }
  $msi = Join-Path $env:RUNNER_TEMP $name
  Invoke-WebRequest "https://github.com/PowerShell/Win32-OpenSSH/releases/download/10.4.0.0p1-Preview/$name" -OutFile $msi
  if ((Get-FileHash $msi -Algorithm SHA256).Hash.ToLower() -ne $sha) { throw "OpenSSH MSI hash mismatch" }
  Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /qn ADDLOCAL=Server" -Wait
}

net user $user $env:LAB_PASSWORD /add /y | Out-Null
net localgroup Administrators $user /add | Out-Null

Set-Service sshd -StartupType Automatic
Start-Service sshd

New-Item -Path HKLM:\SOFTWARE\OpenSSH -Force | Out-Null
if ($Shell -eq "powershell") {
  New-ItemProperty -Path HKLM:\SOFTWARE\OpenSSH -Name DefaultShell -PropertyType String -Force `
    -Value "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" | Out-Null
} else {
  Remove-ItemProperty -Path HKLM:\SOFTWARE\OpenSSH -Name DefaultShell -ErrorAction SilentlyContinue
}

$tree = "C:\fixture"
Remove-Item $tree -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$tree\nested\a\b", "$tree\empty-dir", "$tree\drop" | Out-Null
Set-Content -NoNewline -Encoding ascii "$tree\marker.txt" "lab-fixture $env:TARGET"
Set-Content -Encoding ascii "$tree\hello.txt" "hello"
Set-Content -Encoding ascii "$tree\with space.txt" "space"
Set-Content -Encoding ascii "$tree\nested\a\b\deep.txt" "deep"
icacls $tree /grant "${user}:(OI)(CI)M" | Out-Null

# Administrators read keys from here, and only if the file is locked down.
$keys = "C:\ProgramData\ssh\administrators_authorized_keys"
$probeDir = Join-Path $env:RUNNER_TEMP "probe"
New-Item -ItemType Directory -Force $probeDir | Out-Null
$probe = Join-Path $probeDir "key"
ssh-keygen -q -t ed25519 -N "" -f $probe | Out-Null
Set-Content -Encoding ascii $keys @($env:LAB_KEY, (Get-Content "$probe.pub"))
icacls $keys /inheritance:r /grant "Administrators:F" /grant "SYSTEM:F" | Out-Null

New-NetFirewallRule -Name lab-sshd -DisplayName "Lab sshd" -Direction Inbound -Protocol TCP `
  -LocalPort 22 -Action Allow -Profile Any -ErrorAction SilentlyContinue | Out-Null
Restart-Service sshd

# Self test with a throwaway key; type works in both cmd and PowerShell.
$ok = $false
for ($i = 0; $i -lt 20; $i++) {
  $out = ssh -i $probe -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL `
    -o LogLevel=ERROR "$user@127.0.0.1" "type C:\fixture\marker.txt" 2>&1 | Out-String
  if ($out.Trim() -eq "lab-fixture $env:TARGET") { $ok = $true; break }
  Start-Sleep 3
}
Set-Content -Encoding ascii $keys $env:LAB_KEY
Remove-Item $probeDir -Recurse -Force
if (-not $ok) { Write-Host "::error::sshd self test failed: $out"; exit 1 }
Write-Host "sshd ready for $user on $env:TARGET with $Shell"
