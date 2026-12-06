# Structure and safety checks for every folder in plugins/ and themes/. Runs on every PR.
# Plugin code is built by CI, so plugins may only depend on the EmberSync SDK and may not
# have build scripts (which would run arbitrary code at build time).
$ErrorActionPreference = 'Stop'
$fail = 0
function Fail($msg) { Write-Host "::error::$msg"; $script:fail = 1 }

$ids = @{}
$allowedPlugin = '\.(rs|toml|json|md)$'
$allowedTheme = '\.(json|md|ttf|otf|png|jpg|jpeg|webp)$'

foreach ($dir in Get-ChildItem plugins -Directory | Where-Object { $_.Name -notin 'target', '.cargo' }) {
    $n = $dir.Name
    if ($n -notmatch '^[a-z0-9-]+$') { Fail "plugins/${n}: folder names are lowercase letters, digits and dashes" }
    foreach ($f in 'Cargo.toml', 'ember-plugin.json', 'src/lib.rs') {
        if (-not (Test-Path (Join-Path $dir.FullName $f))) { Fail "plugins/${n}: missing $f" }
    }
    if (Test-Path (Join-Path $dir.FullName 'build.rs')) { Fail "plugins/${n}: build.rs is not allowed" }
    Get-ChildItem $dir.FullName -Recurse -File | Where-Object { $_.FullName -notmatch '[\\/]target[\\/]' } | ForEach-Object {
        if ($_.Name -notmatch $allowedPlugin) { Fail "plugins/${n}: file type not allowed: $($_.Name)" }
    }
    $toml = Get-Content (Join-Path $dir.FullName 'Cargo.toml') -Raw
    if ($toml -match '(?m)^\s*build\s*=') { Fail "plugins/${n}: custom build scripts are not allowed" }
    if ($toml -match '(?m)^\[(build-dependencies|target\.)') { Fail "plugins/${n}: only [dependencies] on the SDK are allowed" }
    if ($toml -match '(?ms)^\[dependencies\](.*?)(^\[|\z)') {
        foreach ($line in ($Matches[1] -split "`n")) {
            $l = $line.Trim()
            if ($l -and -not $l.StartsWith('#') -and $l -notmatch '^embersync-plugin-sdk\b') {
                Fail "plugins/${n}: dependency not allowed: $l (only embersync-plugin-sdk)"
            }
        }
    }
    try {
        $m = Get-Content (Join-Path $dir.FullName 'ember-plugin.json') -Raw | ConvertFrom-Json
        if ($ids.ContainsKey($m.id)) { Fail "plugins/${n}: id $($m.id) is already used by $($ids[$m.id])" } else { $ids[$m.id] = "plugins/$n" }
    } catch { Fail "plugins/${n}: ember-plugin.json is not valid JSON" }
}

foreach ($dir in Get-ChildItem themes -Directory) {
    $n = $dir.Name
    if ($n -notmatch '^[a-z0-9-]+$') { Fail "themes/${n}: folder names are lowercase letters, digits and dashes" }
    if (-not (Test-Path (Join-Path $dir.FullName 'ember-theme.json'))) { Fail "themes/${n}: missing ember-theme.json" }
    Get-ChildItem $dir.FullName -Recurse -File | ForEach-Object {
        if ($_.Name -notmatch $allowedTheme) { Fail "themes/${n}: file type not allowed: $($_.Name)" }
    }
    try {
        $m = Get-Content (Join-Path $dir.FullName 'ember-theme.json') -Raw | ConvertFrom-Json
        if ($ids.ContainsKey($m.id)) { Fail "themes/${n}: id $($m.id) is already used by $($ids[$m.id])" } else { $ids[$m.id] = "themes/$n" }
    } catch { Fail "themes/${n}: ember-theme.json is not valid JSON" }
}

if ($fail) { exit 1 }
Write-Host "Structure OK: $($ids.Count) items"
