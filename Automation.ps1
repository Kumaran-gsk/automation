param(
    [string]$InputFile = "urls.txt",
    [string]$LogFile = "monitor_log.csv"
)

# 🔐 Force TLS 1.2 (fix for modern websites like GitHub)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Create log file with header if it doesn't exist
if (!(Test-Path $LogFile)) {
    "Timestamp,URL,Status,StatusCode" | Out-File $LogFile
}

# Read URLs
$urls = Get-Content $InputFile

foreach ($url in $urls) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    try {
        # Allow redirects, get final response
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10

        if ($response.StatusCode -eq 200) {
            $status = "UP"
        } else {
            $status = "DOWN"
        }

        Write-Host "$url is $status (Status: $($response.StatusCode))"
        "$timestamp,$url,$status,$($response.StatusCode)" | Out-File $LogFile -Append
    }
    catch {
        $code = 0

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

        Write-Host "$url is DOWN (Status: $code)"
        "$timestamp,$url,DOWN,$code" | Out-File $LogFile -Append
    }
}