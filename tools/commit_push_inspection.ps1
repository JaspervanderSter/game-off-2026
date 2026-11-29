# Commit the approved one-shot inspection lenses and synchronize main.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$paths = @(
    'prototypes/prototype_02/scripts/main.gd',
    'prototypes/prototype_02/scripts/ui/hud.gd',
    'prototypes/prototype_02/tests/run_tests.gd',
    'tools/commit_push_inspection.ps1'
)

function Invoke-RepoGit {
    param([string[]]$GitArgs)
    & git -C $repo @GitArgs
    if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs[0]) failed ($LASTEXITCODE)." }
}

if ((Invoke-RepoGit -GitArgs @('branch', '--show-current')) -ne 'main') {
    throw 'Expected main; nothing was staged or pushed.'
}
if ((Invoke-RepoGit -GitArgs @('remote', 'get-url', '--push', 'origin')) -ne 'https://github.com/JaspervanderSter/game-off-2026.git') {
    throw 'Unexpected origin push URL; nothing was staged or pushed.'
}
$gitDir = Invoke-RepoGit -GitArgs @('rev-parse', '--absolute-git-dir')
# Resume this script's interrupted merge after the source conflict was repaired.
if (Test-Path -LiteralPath (Join-Path $gitDir 'MERGE_HEAD')) {
    $mergeHead = (Get-Content -LiteralPath (Join-Path $gitDir 'MERGE_HEAD') -Raw).Trim()
    $remoteHead = Invoke-RepoGit -GitArgs @('rev-parse', 'refs/remotes/origin/main')
    if ($mergeHead -ne $remoteHead) { throw 'Unexpected merge destination; stopped without committing.' }
    $unmerged = @(Invoke-RepoGit -GitArgs @('diff', '--name-only', '--diff-filter=U'))
    if (@($unmerged | Where-Object { $_ -ne 'prototypes/prototype_02/scripts/main.gd' }).Count -gt 0) {
        throw 'Additional unresolved files remain; stopped without committing.'
    }
    $mainPath = Join-Path $repo 'prototypes/prototype_02/scripts/main.gd'
    if (Select-String -LiteralPath $mainPath -Pattern '^(<<<<<<<|=======|>>>>>>>)' -Quiet) {
        throw 'Conflict markers remain in main.gd; stopped without committing.'
    }
    Invoke-RepoGit -GitArgs @('add', '--', 'prototypes/prototype_02/scripts/main.gd', 'tools/commit_push_inspection.ps1')
    Invoke-RepoGit -GitArgs @('diff', '--cached', '--check')
    Invoke-RepoGit -GitArgs @('commit', '--no-edit')
}
foreach ($operation in @('MERGE_HEAD', 'CHERRY_PICK_HEAD', 'rebase-merge', 'rebase-apply')) {
    if (Test-Path -LiteralPath (Join-Path $gitDir $operation)) {
        throw 'Finish the existing Git operation before running this script.'
    }
}
$staged = @(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only'))
if (@($staged | Where-Object { $_ -notin $paths }).Count -gt 0) {
    throw 'Unrelated files are staged. Commit or unstage them first.'
}
# Inspect actual content changes rather than stat-only editor timestamps.
$changed = @(Invoke-RepoGit -GitArgs @('diff', '--name-only'))
$untracked = @(Invoke-RepoGit -GitArgs @('ls-files', '--others', '--exclude-standard'))
if (@(($changed + $untracked) | Where-Object { $_ -notin $paths }).Count -gt 0) {
    throw 'Other local changes remain. Commit or stash them first; nothing was discarded.'
}
Invoke-RepoGit -GitArgs (@('add', '--') + $paths)
Invoke-RepoGit -GitArgs @('diff', '--cached', '--check')
if (@(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only')).Count -gt 0) {
    Invoke-RepoGit -GitArgs @('commit', '-m', 'Use one-shot inspection lenses and slide magnifier away during combat')
}
# Fetch and merge normally to preserve concurrent contributors' changes.
Invoke-RepoGit -GitArgs @('fetch', 'origin', 'main')
& git -C $repo merge --no-edit refs/remotes/origin/main
if ($LASTEXITCODE -ne 0) {
    throw 'Remote changes could not be merged automatically. No push was made. Send git status to resolve the conflict; do not force-push.'
}
Invoke-RepoGit -GitArgs @('push', 'origin', 'main')
Invoke-RepoGit -GitArgs @('status', '--short')
Write-Host 'Inspection changes committed and pushed to origin/main.' -ForegroundColor Green
