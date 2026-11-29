# Commit the mobile inspection and shop lock controls, then synchronize main.
# Run in a normal PowerShell terminal with write access to .git.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$paths = @(
    'prototypes/prototype_02/scripts/main.gd',
    'prototypes/prototype_02/scripts/ui/hud.gd',
    'prototypes/prototype_02/tests/run_tests.gd',
    'tools/commit_push_mobile_controls.ps1'
)

function Invoke-RepoGit {
    param([string[]]$GitArgs)
    & git -C $repo @GitArgs
    if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs[0]) failed ($LASTEXITCODE)." }
}

$branch = Invoke-RepoGit -GitArgs @('branch', '--show-current')
if ($branch -ne 'main') { throw 'Expected main; nothing was staged or pushed.' }
$remote = Invoke-RepoGit -GitArgs @('remote', 'get-url', '--push', 'origin')
if ($remote -ne 'https://github.com/JaspervanderSter/game-off-2026.git') {
    throw 'Unexpected origin push URL; nothing was staged or pushed.'
}
$staged = @(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only'))
if (@($staged | Where-Object { $_ -notin $paths }).Count -gt 0) {
    throw 'Unrelated files are staged. Commit or unstage them first.'
}
Invoke-RepoGit -GitArgs (@('add', '--') + $paths)
Invoke-RepoGit -GitArgs @('diff', '--cached', '--check')
$pending = @(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only'))
if ($pending.Count -gt 0) {
    Invoke-RepoGit -GitArgs @('commit', '-m', 'Add mobile inspection and animated shop lock buttons')
}
$remaining = @(Invoke-RepoGit -GitArgs @('status', '--porcelain'))
if ($remaining.Count -gt 0) {
    throw 'Other local changes remain. Commit or stash them before synchronizing; nothing was discarded.'
}
# Preserve both histories if another contributor has updated main.
Invoke-RepoGit -GitArgs @('fetch', 'origin', 'main')
& git -C $repo merge --no-edit FETCH_HEAD
if ($LASTEXITCODE -ne 0) {
    throw 'Remote changes could not be merged automatically. No push was made. Send git status to resolve the conflict; do not force-push.'
}
Invoke-RepoGit -GitArgs @('push', 'origin', 'main')
Invoke-RepoGit -GitArgs @('status', '--short')
Write-Host 'Mobile controls committed and pushed to origin/main.' -ForegroundColor Green
