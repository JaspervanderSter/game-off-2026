# Publish the reviewed website sources and their generated pages, without force-pushing.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$paths = @(
    'AGENTS.md',
    'README.md',
    'docs/design/Artist Brief.html',
    'docs/design/Prototype 02.md',
    'docs/index.html',
    'docs/tuning-fork-guide.html',
    'prototypes/prototype_02/README.md',
    'prototypes/prototype_02/addons/tuning_fork/plugin.cfg',
    'prototypes/prototype_02/export_android.ps1',
    'prototypes/prototype_02/export_presets.cfg',
    'prototypes/prototype_02/export_windows.ps1',
    'prototypes/prototype_02/project.godot',
    'prototypes/prototype_02/scripts/main.gd',
    'prototypes/prototype_02/scripts/ui/title_screen.gd',
    'prototypes/prototype_02/tests/run_tests.gd',
    'tools/commit_push_guides.ps1',
    'tools/pages/build_artist_brief.py',
    'tools/pages/check_pages.py',
    'tools/pages/content/tuning-fork-guide.html',
    'tools/release_itch.ps1',
    'tools/tuning_fork/README.md',
    'tools/tuning_fork/docs/Gaps.md',
    'tools/tuning_fork/docs/Music.md',
    'tools/tuning_fork/docs/Tool.md',
    'prototypes/prototype_02/scripts/core/title_save_migration.gd',
    'prototypes/prototype_02/scripts/core/title_save_migration.gd.uid'
)
function Invoke-RepoGit {
    param([string[]]$GitArgs)
    & git -C $repo @GitArgs
    if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs[0]) failed ($LASTEXITCODE)." }
}
if ((Invoke-RepoGit -GitArgs @('branch', '--show-current')) -ne 'main') {
    throw 'Expected main. Nothing was staged or pushed.'
}
if ((Invoke-RepoGit -GitArgs @('remote', 'get-url', '--push', 'origin')) -ne 'https://github.com/JaspervanderSter/game-off-2026.git') {
    throw 'Unexpected origin push URL. Nothing was staged or pushed.'
}
$gitDir = Invoke-RepoGit -GitArgs @('rev-parse', '--absolute-git-dir')
foreach ($operation in @('MERGE_HEAD', 'CHERRY_PICK_HEAD', 'rebase-merge', 'rebase-apply')) {
    if (Test-Path -LiteralPath (Join-Path $gitDir $operation)) {
        throw 'Finish the existing Git operation before running this script.'
    }
}
$staged = @(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only'))
$changed = @(Invoke-RepoGit -GitArgs @('diff', '--name-only'))
$untracked = @(Invoke-RepoGit -GitArgs @('ls-files', '--others', '--exclude-standard'))
$unrelated = @(($staged + $changed + $untracked) | Where-Object { $_ -notin $paths })
if ($unrelated.Count -gt 0) {
    throw ('Other local changes remain; nothing was discarded. Commit or stash them first: ' + ($unrelated -join ', '))
}
Push-Location -LiteralPath $repo
try {
    & python tools/pages/check_pages.py
    if ($LASTEXITCODE -ne 0) { throw 'Website validation failed. Nothing was staged.' }
} finally { Pop-Location }
Invoke-RepoGit -GitArgs (@('add', '--') + $paths)
Invoke-RepoGit -GitArgs @('diff', '--cached', '--check')
if (@(Invoke-RepoGit -GitArgs @('diff', '--cached', '--name-only')).Count -gt 0) {
    Invoke-RepoGit -GitArgs @('commit', '-m', 'Standardize the public title as Shapeshifter Duel and preserve desktop saves')
}
Invoke-RepoGit -GitArgs @('fetch', 'origin', 'main')
Invoke-RepoGit -GitArgs @('merge', '--no-edit', 'refs/remotes/origin/main')
Invoke-RepoGit -GitArgs @('push', 'origin', 'HEAD:main')
Invoke-RepoGit -GitArgs @('status', '--short')
Write-Host 'Guides pushed to origin/main. GitHub Pages deployment may take a few minutes.' -ForegroundColor Green
Write-Host 'Review: https://jaspervanderster.github.io/game-off-2026/'
