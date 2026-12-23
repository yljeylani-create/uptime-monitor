# Checks every site in sites.json and saves the results for the status page.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/Uptime.psm1" -Force

$statusFile = "$PSScriptRoot/site/status.json"
$sites = Get-Content -Raw "$PSScriptRoot/sites.json" | ConvertFrom-Json
$previous = $null
if (Test-Path $statusFile) { $previous = Get-Content -Raw $statusFile | ConvertFrom-Json }

$results = foreach ($site in $sites) { Test-Site -Url $site.url }
$now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$status = Update-Status -Previous $previous -Sites $sites -Results $results -Now $now
[IO.File]::WriteAllText($statusFile, (ConvertTo-Json $status -Depth 5))

foreach ($site in $status.sites) {
    $latest = $site.checks[-1]
    $word = if ($latest.up) { 'UP  ' } else { 'DOWN' }
    Write-Output "$word $($site.name) $($latest.ms) ms, $($site.uptime)% uptime"

    # On GitHub, open an issue when a site goes down and close it on recovery.
    if ($env:GITHUB_ACTIONS -ne 'true') { continue }
    $title = "$($site.name) is down"
    switch (Get-StatusChange $site.checks) {
        'down' { gh issue create --title $title --body "$($site.url) stopped responding." }
        'up' {
            $open = gh issue list --state open --limit 200 --json number,title | ConvertFrom-Json
            foreach ($issue in $open) {
                if ($issue.title -eq $title) { gh issue close $issue.number --comment 'The site is back up.' }
            }
        }
    }
}
