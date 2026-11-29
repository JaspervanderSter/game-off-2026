# Publish the reviewed website sources and their generated pages, without force-pushing.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$paths = @(
    'docs/assets/artist-brief/exit.mp4',
    'docs/assets/artist-brief/exit_poster.png',
    'docs/assets/artist-brief/gameplay.mp4',
    'docs/assets/artist-brief/gameplay_poster.png',
    'docs/assets/artist-brief/motion.mp4',
    'docs/assets/artist-brief/motion_poster.png',
    'docs/assets/artist-brief/preparation.png',
    'docs/assets/artist-brief/roster.png',
    'docs/assets/artist-brief/shapeshift.mp4',
    'docs/assets/artist-brief/shapeshift_poster.png',
    'docs/assets/artist-brief/token-00.png',
    'docs/assets/artist-brief/token-01.png',
    'docs/assets/artist-brief/token-02.png',
    'docs/assets/artist-brief/token-03.png',
    'docs/assets/artist-brief/token-04.png',
    'docs/assets/artist-brief/token-05.png',
    'docs/assets/artist-brief/token-06.png',
    'docs/assets/artist-brief/token-07.png',
    'docs/assets/artist-brief/token-08.png',
    'docs/assets/artist-brief/token-09.png',
    'docs/assets/artist-brief/token-10.png',
    'docs/assets/artist-brief/token-11.png',
    'docs/assets/artist-brief/token-12.png',
    'docs/assets/artist-brief/token-13.png',
    'docs/assets/artist-brief/token-14.png',
    'docs/assets/artist-brief/token-15.png',
    'docs/assets/artist-brief/token-16.png',
    'docs/assets/artist-brief/token-17.png',
    'docs/assets/artist-brief/token-18.png',
    'docs/assets/artist-brief/token-19.png',
    'docs/assets/artist-brief/token-20.png',
    'docs/assets/artist-brief/token-21.png',
    'docs/assets/artist-brief/token-22.png',
    'docs/assets/artist-brief/token-23.png',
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
    'prototypes/prototype_02/tools/capture_site_media.gd',
    'tools/pages/README.md',
    'tools/pages/assets/artist_brief/exit.mp4',
    'tools/pages/assets/artist_brief/exit_poster.png',
    'tools/pages/assets/artist_brief/gameplay.mp4',
    'tools/pages/assets/artist_brief/gameplay_poster.png',
    'tools/pages/assets/artist_brief/motion.mp4',
    'tools/pages/assets/artist_brief/motion_poster.png',
    'tools/pages/assets/artist_brief/preparation.png',
    'tools/pages/assets/artist_brief/roster.png',
    'tools/pages/assets/artist_brief/roster_tokens.png',
    'tools/pages/assets/artist_brief/shapeshift.mp4',
    'tools/pages/assets/artist_brief/shapeshift_poster.png',
    'tools/pages/build_artist_brief.py',
    'tools/pages/build_character_guide.py',
    'tools/pages/build_resources.py',
    'tools/pages/content/audio.html',
    'tools/pages/content/how-to-play.html',
    'tools/pages/content/tuning-fork-guide.html',
    'tools/pages/page_theme.py',
    'tools/pages/player_reference.py',
    'tools/pages/refresh_game_media.py',
    'tools/tuning_fork/guide/Getting started.html',
    'docs/assets/site.js',
    'tools/pages/check_pages.py',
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
    Invoke-RepoGit -GitArgs @('commit', '-m', 'Refresh concise player and audio guides for the island journey')
}
Invoke-RepoGit -GitArgs @('fetch', 'origin', 'main')
Invoke-RepoGit -GitArgs @('merge', '--no-edit', 'refs/remotes/origin/main')
Invoke-RepoGit -GitArgs @('push', 'origin', 'HEAD:main')
Invoke-RepoGit -GitArgs @('status', '--short')
Write-Host 'Guides pushed to origin/main. GitHub Pages deployment may take a few minutes.' -ForegroundColor Green
Write-Host 'Review: https://jaspervanderster.github.io/game-off-2026/'
