<#
.SYNOPSIS
  Start a task: new branch <agent>/<task> from a fresh origin/main, in its own worktree.

.EXAMPLE
  .\tools\new_task.ps1 -Agent claude -Task hit-stop
  # branch claude/hit-stop, worktree C:\AI PROJECTS 2027\Hakuyo-wt\hit-stop
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('claude', 'antigravity', 'fix', 'chore', 'docs')]
    [string]$Agent,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9][a-z0-9-]*$')]
    [string]$Task,

    # Folder that holds all worktrees. Default: a "Hakuyo-wt" folder next to the main repo.
    [string]$Root
)

$ErrorActionPreference = 'Stop'

# The main repo folder (the first entry in "git worktree list"), so this works from any worktree.
$mainRepo = ((git worktree list --porcelain) | Select-Object -First 1) -replace '^worktree ', ''
if (-not $mainRepo) { throw 'Run this inside the Hakuyo repo or one of its worktrees.' }
if (-not $Root) { $Root = Join-Path (Split-Path $mainRepo -Parent) 'Hakuyo-wt' }

$branch = "$Agent/$Task"
$path = Join-Path $Root $Task

if (Test-Path $path) { throw "Folder already exists: $path" }
git show-ref --verify --quiet "refs/heads/$branch"
if ($LASTEXITCODE -eq 0) { throw "Branch already exists: $branch" }

git fetch origin main
if ($LASTEXITCODE -ne 0) { throw 'git fetch failed.' }

New-Item -ItemType Directory -Force $Root | Out-Null
# --no-track: the branch tracks origin/<branch> after the first "git push -u", not origin/main.
git worktree add --no-track -b $branch $path origin/main
if ($LASTEXITCODE -ne 0) { throw 'git worktree add failed.' }

Write-Host ''
Write-Host "Branch:   $branch"
Write-Host "Worktree: $path"
Write-Host "Next:     open that folder in a new agent session; first push with: git push -u origin $branch"
