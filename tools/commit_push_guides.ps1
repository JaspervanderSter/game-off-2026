# Publish the reviewed website sources and their generated pages, without force-pushing.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$paths = @(
    'docs/assets/site.css',
    'docs/audio.html',
    'docs/design/Artist Brief.html',
    'docs/design/Artist Brief.md',
    'docs/design/character_pngs/Character Guide.html',
    'docs/design/character_pngs/Character Guide.md',
    'docs/how-to-play.html',
    'docs/index.html',
    'docs/tuning-fork-guide.html',
    'docs/tuning-fork.html',
    'tools/pages/README.md',
    'tools/pages/assets/itch-cover.jpg',
    'tools/pages/build_character_guide.py',
    'tools/pages/check_pages.py',
    'tools/pages/content/how-to-play.html',
    'tools/pages/content/tuning-fork-guide.html',
    'tools/pages/itch_card.py',
    'tools/pages/player_reference.py',
    'tools/pages/assets/itch-cover.png',
    'tools/pages/character_reference.py',
    'tools/commit_push_guides.ps1'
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
    Invoke-RepoGit -GitArgs @('commit', '-m', 'Complete character reference and refresh the game cover')
}
Invoke-RepoGit -GitArgs @('fetch', 'origin', 'main')
Invoke-RepoGit -GitArgs @('merge', '--no-edit', 'refs/remotes/origin/main')
Invoke-RepoGit -GitArgs @('push', 'origin', 'HEAD:main')
Invoke-RepoGit -GitArgs @('status', '--short')
Write-Host 'Guides pushed to origin/main. GitHub Pages deployment may take a few minutes.' -ForegroundColor Green
Write-Host 'Review: https://jaspervanderster.github.io/game-off-2026/'
