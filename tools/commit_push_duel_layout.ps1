# Commit the approved compact duel layout and push it to the authorized main.
# Run from a normal PowerShell terminal when the agent's .git access is read-only.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$paths = @(
    'prototypes/prototype_02/scripts/core/rules.gd',
    'prototypes/prototype_02/scripts/main.gd',
    'prototypes/prototype_02/scripts/ui/board_view.gd',
    'prototypes/prototype_02/scripts/ui/hud.gd',
    'prototypes/prototype_02/scripts/ui/rule_spotlight.gd',
    'prototypes/prototype_02/tests/capture.gd',
    'prototypes/prototype_02/tests/perf_benchmark.gd',
    'prototypes/prototype_02/tests/run_tests.gd',
    'tools/commit_push_duel_layout.ps1'
)

function Invoke-RepoGit {
    param([string[]]$GitArgs)
    & git -C $repo @GitArgs
    if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs[0]) failed ($LASTEXITCODE)." }
}

$branch = Invoke-RepoGit -GitArgs @('branch', '--show-current')
if ($branch -ne 'main') { throw 'Expected main; no changes were staged or pushed.' }
$remote = Invoke-RepoGit -GitArgs @('remote', 'get-url', '--push', 'origin')
if ($remote -ne 'https://github.com/JaspervanderSter/game-off-2026.git') {
    throw 'Unexpected origin push URL; no changes were staged or pushed.'
}
$staged = @(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only'))
if (@($staged | Where-Object { $_ -notin $paths }).Count -gt 0) {
    throw 'Unrelated files are staged. Commit or unstage them first.'
}
Invoke-RepoGit -GitArgs (@('add', '--') + $paths)
Invoke-RepoGit -GitArgs @('diff', '--cached', '--check')
$pending = @(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only'))
if ($pending.Count -gt 0) {
    Invoke-RepoGit -GitArgs @('commit', '-m', 'Enlarge shared duel layout and keep fight button clear of board')
}
$remaining = @(Invoke-RepoGit -GitArgs @('status', '--porcelain'))
if ($remaining.Count -gt 0) {
    throw 'Other local changes remain. Commit or stash them before synchronizing; nothing was discarded.'
}
# Another contributor may have pushed since the last local fetch. Merge the
# fetched main normally so both histories (including our layout commit) survive.
Invoke-RepoGit -GitArgs @('fetch', 'origin', 'main')
& git -C $repo merge --no-edit FETCH_HEAD
if ($LASTEXITCODE -ne 0) {
    throw 'Remote changes could not be merged automatically. No push was made. Send git status so the conflict can be resolved; do not force-push.'
}
Invoke-RepoGit -GitArgs @('push', 'origin', 'main')
Invoke-RepoGit -GitArgs @('status', '--short')
