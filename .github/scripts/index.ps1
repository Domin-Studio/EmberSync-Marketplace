# Build the index EmberSync reads (plugins.json, themes.json) from the folders and the packages
# CI just built in out/. Nobody edits these files: they are generated on every merge to main and
# published next to the packages in the rolling "packages" release.
param([string]$Out = 'out', [string]$Repo = 'Domin-Studio/EmberSync-Marketplace', [string]$Tag = 'packages')
$ErrorActionPreference = 'Stop'
$today = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd')
$utf8 = New-Object System.Text.UTF8Encoding $false

function Changelog($dir) {
    $p = Join-Path $dir 'CHANGELOG.md'
    if (-not (Test-Path $p)) { return '' }
    $lines = Get-Content $p
    $start = ($lines | Select-String -Pattern '^## ' | Select-Object -First 1).LineNumber
    if (-not $start) { return '' }
    $body = @()
    foreach ($l in $lines[$start..($lines.Count - 1)]) { if ($l -match '^## ') { break }; if ($l.Trim()) { $body += $l.Trim() } }
    return ($body -join "`n")
}

function Entry($m, $dir, $asset, $category, $perms) {
    $file = Join-Path $Out $asset
    @{
        id            = $m.id
        name          = $m.name
        author        = $m.author
        description   = $m.description
        category      = $category
        repository    = $Repo
        status        = $(if ($m.id -like 'studio.domin.*') { 'verified' } else { 'community' })
        featured      = $false
        tags          = @($category.ToLower())
        permissions   = @($perms)
        dependencies  = @()
        min_embersync = $m.min_embersync
        release       = @{
            version   = $m.version
            tag       = $Tag
            asset     = $asset
            sha256    = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
            size      = (Get-Item $file).Length
            published = $today
            changelog = (Changelog $dir)
        }
    }
}

$plugins = @()
foreach ($dir in Get-ChildItem plugins -Directory | Where-Object { $_.Name -notin 'target', '.cargo' } | Sort-Object Name) {
    $m = Get-Content (Join-Path $dir.FullName 'ember-plugin.json') -Raw | ConvertFrom-Json
    $plugins += Entry $m $dir.FullName "$($m.id)-$($m.version).emberplugin" $m.effects[0].category $m.permissions
}
$themes = @()
foreach ($dir in Get-ChildItem themes -Directory | Sort-Object Name) {
    $m = Get-Content (Join-Path $dir.FullName 'ember-theme.json') -Raw | ConvertFrom-Json
    $cat = $(if ($m.mode -eq 'light') { 'Light' } else { 'Dark' })
    $themes += Entry $m $dir.FullName "$($m.id)-$($m.version).embertheme" $cat @()
}

foreach ($k in @(@('plugins', $plugins), @('themes', $themes))) {
    $doc = @{ schema = 1; kind = $k[0]; generated = $today; entries = @($k[1]) }
    [IO.File]::WriteAllText((Join-Path (Resolve-Path $Out) "$($k[0]).json"), ($doc | ConvertTo-Json -Depth 8), $utf8)
}
Write-Host "Index: $($plugins.Count) plugins, $($themes.Count) themes"
