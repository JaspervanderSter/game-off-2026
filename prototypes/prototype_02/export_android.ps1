# Exports a signed Android APK of Shapeshifters Duel (see README, "Android build").
#
#   .\export_android.ps1 [-Godot <path to Godot_v4.x_console.exe>] [-Out <folder>]
#
# Produces <Out>\ShapeshiftersDuel.apk (arm64-v8a and armeabi-v7a, landscape).
# The version name is project.godot's config/version plus the commit; the
# version code is the number of commits on HEAD, so every new commit installs
# over the previous APK.
#
# Signing: the first run creates a release keystore in
# %USERPROFILE%\Tools\Android\shapeshifters-release.keystore and keeps its
# password in %LOCALAPPDATA%\ShapeshiftersDuelRelease\android-keystore.txt.
# Neither is in the repository. Back both up: an APK signed with another key
# cannot update an installed one.
#
# Needs the Android export templates and the editor's Android SDK and Java SDK
# paths (Editor Settings > Export > Android).
param(
	[string]$Godot = "",
	[string]$Out = ""
)

$ErrorActionPreference = "Stop"
$project = $PSScriptRoot
$repo = [System.IO.Path]::GetFullPath((Join-Path $project "..\.."))
if (-not $Out) { $Out = Join-Path $repo "export\ShapeshiftersDuel-Android" }
$Out = [System.IO.Path]::GetFullPath($Out)
$apk = Join-Path $Out "ShapeshiftersDuel.apk"
$keystore = Join-Path $env:USERPROFILE "Tools\Android\shapeshifters-release.keystore"
$secretFile = Join-Path $env:LOCALAPPDATA "ShapeshiftersDuelRelease\android-keystore.txt"
$alias = "shapeshifters"

function Find-Godot {
	if ($Godot) { return $Godot }
	if ($env:GODOT) { return $env:GODOT }
	foreach ($name in @("godot", "godot4", "godot.exe")) {
		$cmd = Get-Command $name -ErrorAction SilentlyContinue
		if ($cmd) { return $cmd.Source }
	}
	$candidates = Get-ChildItem -Path "$env:USERPROFILE\Tools\Godot", "C:\Godot*" -Filter "Godot_v4*_console.exe" -Recurse -Depth 1 -ErrorAction SilentlyContinue
	if ($candidates) {
		return ($candidates | Sort-Object { [version]($_.BaseName -replace '^Godot_v([\d.]+).*', '$1') } -Descending | Select-Object -First 1).FullName
	}
	throw "Godot 4 not found. Pass -Godot <path to Godot_v4.x_console.exe> or set `$env:GODOT."
}

function Find-Keytool {
	# The Java SDK the Godot editor uses for Android, then JAVA_HOME, then PATH.
	$settings = Get-ChildItem -Path (Join-Path $env:APPDATA "Godot") -Filter "editor_settings-4*.tres" -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
	$homes = @()
	if ($settings) {
		$match = Select-String -LiteralPath $settings.FullName -Pattern 'export/android/java_sdk_path = "(.*)"'
		if ($match) { $homes += $match.Matches[0].Groups[1].Value }
	}
	if ($env:JAVA_HOME) { $homes += $env:JAVA_HOME }
	foreach ($javaHome in $homes) {
		$path = Join-Path $javaHome "bin\keytool.exe"
		if (Test-Path -LiteralPath $path) { return $path }
	}
	$cmd = Get-Command "keytool" -ErrorAction SilentlyContinue
	if ($cmd) { return $cmd.Source }
	throw "keytool not found. Set the Java SDK path in Godot (Editor Settings > Export > Android) or JAVA_HOME."
}

$exe = Find-Godot

# 1. Release keystore, created once and kept outside the repository.
if (-not (Test-Path -LiteralPath $keystore)) {
	if (Test-Path -LiteralPath $secretFile) { throw "$secretFile exists but $keystore is missing. Restore the keystore from your backup." }
	$keytool = Find-Keytool
	$bytes = New-Object byte[] 24
	[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
	$password = ([Convert]::ToBase64String($bytes) -replace '[+/=]', 'x')
	New-Item -ItemType Directory -Force (Split-Path $keystore), (Split-Path $secretFile) | Out-Null
	# keytool reports progress on stderr, which PowerShell 5.1 can turn into errors.
	$ErrorActionPreference = "Continue"
	& $keytool -genkeypair -keystore $keystore -alias $alias -keyalg RSA -keysize 2048 -validity 10000 -storepass $password -keypass $password -dname "CN=Shapeshifters Duel" 2>&1 | Out-Null
	$ErrorActionPreference = "Stop"
	if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $keystore)) { throw "keytool could not create $keystore." }
	Set-Content -LiteralPath $secretFile -Value $password -Encoding ascii -NoNewline
	Write-Host "Created the release keystore $keystore (password in $secretFile). Back up both files."
}
if (-not (Test-Path -LiteralPath $secretFile)) { throw "Keystore password file $secretFile is missing." }
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $keystore
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $alias
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = (Get-Content -LiteralPath $secretFile -Raw).Trim()

# 2. Version: config/version+commit, and the commit count as version code.
$version = ((Select-String -LiteralPath (Join-Path $project "project.godot") -Pattern '^config/version="(.*)"').Matches[0].Groups[1].Value)
$short = (& git -C $repo rev-parse --short HEAD).Trim()
$code = [int](& git -C $repo rev-list --count HEAD).Trim()
if ($LASTEXITCODE -ne 0) { throw "Git failed to read the commit." }

# The preset holds placeholders; fill them for this export and restore the file afterwards.
$presets = Join-Path $project "export_presets.cfg"
$original = [IO.File]::ReadAllBytes($presets)
try {
	$text = [IO.File]::ReadAllText($presets)
	$text = $text -replace '(?m)^version/code=.*$', "version/code=$code"
	$text = $text -replace '(?m)^version/name=.*$', "version/name=`"$version+$short`""
	[IO.File]::WriteAllText($presets, $text)

	if (Test-Path $Out) { Remove-Item -Recurse -Force $Out }
	New-Item -ItemType Directory -Force $Out | Out-Null
	& $exe --headless --audio-driver Dummy --path $project --import | Out-Null
	if ($LASTEXITCODE -ne 0) { throw "Godot import failed. Check the errors above." }
	& $exe --headless --audio-driver Dummy --path $project --export-release "Android" $apk
	if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $apk)) { throw "Godot Android export failed. Check the errors above." }
	Remove-Item -LiteralPath "$apk.idsig" -ErrorAction SilentlyContinue
} finally {
	[IO.File]::WriteAllBytes($presets, $original)
	Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
}
Write-Host "Exported $apk (version $version+$short, code $code)"
