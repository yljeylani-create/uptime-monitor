$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/Uptime.psm1" -Force
$script:failed = 0

function Assert-Equal($Name, $Actual, $Expected) {
    if ("$Actual" -ceq "$Expected") { Write-Output "PASS $Name" }
    else { $script:failed++; Write-Output "FAIL ${Name}: got '$Actual', expected '$Expected'" }
}
function New-Checks([bool[]]$Ups) { $Ups | ForEach-Object { [pscustomobject]@{ t = 1; up = $_; ms = 10 } } }

Assert-Equal 'uptime of no checks' (Get-UptimePercent @()) 0
Assert-Equal 'uptime rounds to two decimals' (Get-UptimePercent (New-Checks $true, $true, $false)) 66.67

Assert-Equal 'steady site has no change' (Get-StatusChange (New-Checks $true, $true)) ''
Assert-Equal 'outage is a change' (Get-StatusChange (New-Checks $true, $false)) 'down'
Assert-Equal 'ongoing outage is not a new change' (Get-StatusChange (New-Checks $false, $false)) ''
Assert-Equal 'recovery is a change' (Get-StatusChange (New-Checks $false, $true)) 'up'
Assert-Equal 'down on the first check is a change' (Get-StatusChange (New-Checks $false)) 'down'

$sites = @([pscustomobject]@{ name = 'A'; url = 'https://a.test' })
$up = @([pscustomobject]@{ up = $true; ms = 5 })
$down = @([pscustomobject]@{ up = $false; ms = 5 })

$first = Update-Status -Previous $null -Sites $sites -Results $up -Now 100
Assert-Equal 'first run saves one check' $first.sites[0].checks.Count 1

# Go through JSON, as real runs do.
$saved = ConvertTo-Json $first -Depth 5 | ConvertFrom-Json
$second = Update-Status -Previous $saved -Sites $sites -Results $down -Now 200
Assert-Equal 'second run adds to history' (($second.sites[0].checks | ForEach-Object { $_.t }) -join ',') '100,200'
Assert-Equal 'uptime is updated' $second.sites[0].uptime 50

$third = Update-Status -Previous $second -Sites $sites -Results $up -Now 300 -Keep 2
Assert-Equal 'old checks are dropped' (($third.sites[0].checks | ForEach-Object { $_.t }) -join ',') '200,300'

$other = @([pscustomobject]@{ name = 'B'; url = 'https://b.test' })
$swapped = Update-Status -Previous $second -Sites $other -Results $up -Now 300
Assert-Equal 'removed sites disappear' (($swapped.sites | ForEach-Object { $_.name }) -join ',') 'B'

$refused = Test-Site -Url 'http://127.0.0.1:1/' -Attempts 1 -TimeoutSec 5 -WarningAction SilentlyContinue
Assert-Equal 'refused connection is down' $refused.up $false

if ($script:failed) { Write-Output "$script:failed failed"; exit 1 }
Write-Output 'All tests passed'
exit 0
