# Raji Linux OS: send the current version to GitHub as a TEST build. It is built and checked, but not released:
# installed systems keep the current version until the test is merged.
param([string]$Version = '0.2.1')
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$branch = "v$Version"
function Run([string]$exe, [string[]]$a) { & $exe @a; if ($LASTEXITCODE -ne 0) { throw "$exe $($a -join ' ') failed. Run this again; if it repeats, send the message to Claude." } }
if ((& git branch --show-current) -ne $branch) { Run 'git' @('checkout', '-B', $branch) }
Run 'git' @('add', '-A')
if (& git ls-files '*.key') { throw 'A private key is in the upload list. Stopped.' }
if (& git status --porcelain) { Run 'git' @('commit', '-m', "Raji Linux OS $Version") }
Run 'git' @('push', '-u', 'origin', $branch)
$n = & gh pr list --repo RajiLabs/raji-linux --head $branch --state open --json number --jq '.[].number'
if (-not $n) { Run 'gh' @('pr', 'create', '--repo', 'RajiLabs/raji-linux', '--base', 'main', '--head', $branch, '--title', "Raji Linux OS $Version", '--body', 'Test build. Merge only after the VM test passes.') }
Write-Host "`nDone. Test build: https://github.com/RajiLabs/raji-linux/actions" -ForegroundColor Green
