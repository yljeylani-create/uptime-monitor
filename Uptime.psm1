# Works in Windows PowerShell 5.1 and PowerShell 7.

# Requests a URL. Retries before reporting it down, so one blip is not an outage.
function Test-Site {
    param(
        [Parameter(Mandatory)][string]$Url,
        [int]$Attempts = 2,
        [int]$TimeoutSec = 15,
        [int]$WaitSec = 5
    )
    $ProgressPreference = 'SilentlyContinue'
    for ($i = 1; $i -le $Attempts; $i++) {
        if ($i -gt 1) { Start-Sleep -Seconds $WaitSec }
        $up = $false
        $watch = [Diagnostics.Stopwatch]::StartNew()
        try {
            $null = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec $TimeoutSec -ErrorAction Stop
            $up = $true
        } catch {
            Write-Warning "$Url attempt ${i}: $($_.Exception.Message)"
        }
        $ms = [int]$watch.ElapsedMilliseconds
        if ($up) { break }
    }
    [pscustomobject]@{ up = $up; ms = $ms }
}

# Percentage of checks that were up, to two decimals.
function Get-UptimePercent {
    param([object[]]$Checks)
    if (-not $Checks) { return 0 }
    $up = @($Checks | Where-Object { $_.up }).Count
    [math]::Round(100 * $up / $Checks.Count, 2)
}

# 'down' or 'up' when the newest check differs from the one before, else nothing.
function Get-StatusChange {
    param([object[]]$Checks)
    if (-not $Checks) { return }
    $now = $Checks[-1].up
    $before = if ($Checks.Count -gt 1) { $Checks[-2].up } else { $true }
    if ($now -ne $before) { if ($now) { 'up' } else { 'down' } }
}

# Adds one new result per site to the saved history. Results line up with Sites.
# Sites removed from the config drop out, and only the newest checks are kept.
function Update-Status {
    param($Previous, [object[]]$Sites, [object[]]$Results, [long]$Now, [int]$Keep = 168)
    $history = @{}
    foreach ($site in $Previous.sites) { $history[$site.url] = @($site.checks) }

    $updated = for ($i = 0; $i -lt $Sites.Count; $i++) {
        $url = $Sites[$i].url
        $check = [pscustomobject]@{ t = $Now; up = $Results[$i].up; ms = $Results[$i].ms }
        $old = if ($history.ContainsKey($url)) { $history[$url] } else { @() }
        $checks = @(@($old) + $check | Select-Object -Last $Keep)
        [pscustomobject]@{
            name   = $Sites[$i].name
            url    = $url
            uptime = Get-UptimePercent $checks
            checks = $checks
        }
    }
    [pscustomobject]@{ updated = $Now; sites = @($updated) }
}

Export-ModuleMember -Function Test-Site, Get-UptimePercent, Get-StatusChange, Update-Status
