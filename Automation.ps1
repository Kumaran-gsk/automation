param(
    [string]$InputFile = "urls.txt",
    [string]$LogFile = "monitor_log.csv"
)

# 🔐 Force TLS 1.2
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$results = @()

# Create log file with header if it doesn't exist
if (!(Test-Path $LogFile)) {
    "Timestamp,URL,Status,StatusCode" | Out-File $LogFile
}

$urls = Get-Content $InputFile

foreach ($url in $urls) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $status = "DOWN"
    $code = 0

    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10

        if ($response.StatusCode -eq 200) {
            $status = "UP"
            $code = 200
        } else {
            $code = $response.StatusCode
        }
    }
    catch {
        # Safely extract status code if available
        if ($_.Exception.PSObject.Properties.Name -contains "Response") {
            if ($_.Exception.Response -ne $null) {
                try {
                    $code = [int]$_.Exception.Response.StatusCode
                } catch {
                    $code = 0
                }
            }
        }
    }

    # Store result for table
    $results += [PSCustomObject]@{
        URL        = $url
        Status     = $status
        StatusCode = $code
    }

    # Append to CSV log
    "$timestamp,$url,$status,$code" | Out-File $LogFile -Append
}

# 📊 Print table in Azure DevOps logs
Write-Host "##[section]Website Monitoring Results"
$results | Format-Table -AutoSize | Out-String | Write-Host

# 🚨 Highlight failures (fixed .Count issue)
$downSites = @($results | Where-Object { $_.Status -eq "DOWN" })

if ($downSites.Count -gt 0) {
    Write-Host "##[error]Some sites are DOWN:"
    $downSites | Format-Table -AutoSize | Out-String | Write-Host
}

# ❌ Optional: Fail pipeline if any site is down
if ($downSites.Count -gt 0) {
    Write-Host "##vso[task.complete result=Failed;]One or more sites are DOWN"
    exit 1
}
