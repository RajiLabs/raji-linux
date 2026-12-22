# Raji Linux one-time setup for Windows. Creates the signing key and the GitHub repo.
$ErrorActionPreference = 'Stop'
$repo   = 'RajiLabs/raji-linux'
$keyDir = 'C:\RajiLabs-Secrets\raji-linux'
Set-Location $PSScriptRoot

function Run([string]$exe, [string[]]$a) {
    & $exe @a
    if ($LASTEXITCODE -ne 0) { throw "$exe $($a -join ' ') failed ($LASTEXITCODE)" }
}

function Update-ToolPath {
    # Pick up freshly installed tools without needing a new window
    $env:Path = (@(
        [Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User'),
        "$env:LOCALAPPDATA\Microsoft\WinGet\Links", "$env:ProgramFiles\WinGet\Links", $env:Path
    ) | Where-Object { $_ }) -join [IO.Path]::PathSeparator
}
function Find-Tool([string[]]$names) {
    foreach ($n in $names) {
        $c = Get-Command $n -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($c) { return $c.Source }
    }
}

# winget installs cosign under the name cosign-windows-amd64, so look for both
$tools = [ordered]@{
    git    = @{ Id = 'Git.Git';         Names = @('git') }
    gh     = @{ Id = 'GitHub.cli';      Names = @('gh') }
    cosign = @{ Id = 'Sigstore.Cosign'; Names = @('cosign', 'cosign-windows-amd64') }
}
Update-ToolPath
$cosign = $null
foreach ($t in $tools.Keys) {
    $exe = Find-Tool $tools[$t].Names
    if (-not $exe) {
        & winget install --exact --id $tools[$t].Id
        Update-ToolPath
        $exe = Find-Tool $tools[$t].Names
    }
    if (-not $exe) { throw "$t could not be found after installing it. Send this message to Claude." }
    Write-Host "Found $t : $exe"
    if ($t -eq 'cosign') { $cosign = $exe }
}

Write-Host "`nThis creates a PUBLIC GitHub repo: $repo"
Write-Host 'It holds only this build recipe. Your private rajilabs repo is not touched.'
if ((Read-Host 'Type YES to continue') -cne 'YES') { Write-Host 'Stopped. Nothing was published.'; exit }

New-Item -ItemType Directory -Force $keyDir | Out-Null
if (-not (Test-Path "$keyDir\cosign.key")) {
    Write-Host "`nCreating the signing key. When asked for a password, press Enter both times."
    Push-Location $keyDir
    try { Run $cosign @('generate-key-pair') } finally { Pop-Location }
}
New-Item -ItemType Directory -Force 'system_files\etc\pki\containers' | Out-Null
Copy-Item "$keyDir\cosign.pub" 'system_files\etc\pki\containers\raji-linux.pub' -Force
Copy-Item "$keyDir\cosign.pub" 'cosign.pub' -Force

function Test-GitHubSignIn {
    # Signed in, with permission to upload the build workflow
    $ErrorActionPreference = 'Continue'
    $out = & gh auth status --hostname github.com 2>&1 | Out-String
    ($LASTEXITCODE -eq 0) -and ($out -match "'workflow'")
}
function Invoke-Retry([string]$what, [scriptblock]$try) {
    foreach ($n in 1..4) {
        & $try | Out-Host
        if ($LASTEXITCODE -eq 0) { return }
        if ($n -lt 4) { Write-Host "$what did not get through (try $n of 4). Trying again in 10 seconds..." -ForegroundColor Yellow; Start-Sleep 10 }
    }
    throw "$what failed 4 times. This is usually the internet connection. Nothing is lost: run setup again on a steadier connection."
}
if (-not (Test-GitHubSignIn)) {
    Invoke-Retry 'GitHub sign-in' { & gh auth login --hostname github.com --git-protocol https --web --scopes workflow }
}
Run 'gh' @('auth', 'setup-git')

if (-not (Test-Path '.git')) { Run 'git' @('init', '-b', 'main') }
Run 'git' @('config', 'user.name', 'RajiLabs')
Run 'git' @('config', 'user.email', '371240827+RajiLabs@users.noreply.github.com')
Run 'git' @('add', '-A')
if (git ls-files '*.key') { throw 'A private key is in the upload list. Stopped.' }
if (git status --porcelain) { Run 'git' @('commit', '-m', 'Raji Linux 0.1') }

if (-not (git remote)) {
    # If an earlier try made the repo but lost the connection, link to it instead of failing
    $ErrorActionPreference = 'Continue'
    & gh repo view $repo --json name 2>&1 | Out-Null
    $exists = $LASTEXITCODE -eq 0
    $ErrorActionPreference = 'Stop'
    if ($exists) { Run 'git' @('remote', 'add', 'origin', "https://github.com/$repo.git") }
    else { Run 'gh' @('repo', 'create', $repo, '--public', '--source', '.', '--remote', 'origin') }
}
Invoke-Retry 'Saving the signing key' { Get-Content "$keyDir\cosign.key" -Raw | gh secret set SIGNING_SECRET --repo $repo }
Invoke-Retry 'Upload' { & git push -u origin main }
Write-Host "`nDone. Watch the build: https://github.com/$repo/actions"
