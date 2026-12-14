# ForenShield - Physical Android Device Wi-Fi / Hotspot Demo Launcher
# Automatically updates mobile\.env with your laptop's current Wi-Fi IPv4,
# starts the PHP API on 0.0.0.0:8000 if not already running, and runs Flutter.

$ErrorActionPreference = "Stop"

$mobileDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$apiDir = Join-Path $mobileDir "api"
$envFile = Join-Path $mobileDir ".env"
$phpExe = "C:\xampp\php\php.exe"
$adbExe = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"

if (-not (Test-Path $phpExe)) {
    Write-Error "PHP executable not found at $phpExe"
    exit 1
}

# 1. Detect current Wi-Fi / Hotspot IPv4 address
$wifiIpObj = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object {
        $_.IPAddress -ne "127.0.0.1" -and
        $_.IPAddress -notlike "169.254.*" -and
        $_.InterfaceAlias -match "Wi-Fi|WLAN|Wireless"
    } |
    Select-Object -First 1

if (-not $wifiIpObj) {
    $wifiIpObj = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -ne "127.0.0.1" -and $_.IPAddress -notlike "169.254.*" } |
        Select-Object -First 1
}

if (-not $wifiIpObj) {
    Write-Error "Could not detect an active Wi-Fi/Hotspot IPv4 address. Connect your laptop to your phone hotspot first."
    exit 1
}

$ip = $wifiIpObj.IPAddress
$apiUrl = "http://$($ip):8000"
Write-Host "Detected Laptop IP ($($wifiIpObj.InterfaceAlias)): $ip" -ForegroundColor Cyan

# 2. Update mobile\.env without UTF-8 BOM so flutter_dotenv parses every key cleanly
$envLines = @(
    "APP_ENV=development"
    "API_BASE_URL=$apiUrl"
    "API_TIMEOUT=15000"
    "USE_MOCK_API=false"
)
[System.IO.File]::WriteAllLines($envFile, $envLines, (New-Object System.Text.UTF8Encoding $false))
Write-Host "Updated $envFile -> API_BASE_URL=$apiUrl" -ForegroundColor Green

# 3. Start PHP server on 0.0.0.0:8000 if port 8000 is not listening
$listening = Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue
if (-not $listening) {
    Write-Host "Starting PHP API server on 0.0.0.0:8000 in a new window..." -ForegroundColor Yellow
    Start-Process -FilePath $phpExe -ArgumentList "-S", "0.0.0.0:8000", "-t", $apiDir -WorkingDirectory $apiDir
    Start-Sleep -Seconds 2
} else {
    Write-Host "PHP server is already listening on port 8000." -ForegroundColor Green
}

# 4. Check connected physical Android devices over USB debugging
if (Test-Path $adbExe) {
    Write-Host "`nConnected ADB devices:" -ForegroundColor Cyan
    & $adbExe devices
}

# 5. Launch Flutter debug build onto physical device
Write-Host "`nLaunching ForenShield with API_BASE_URL=$apiUrl ..." -ForegroundColor Cyan
Push-Location $mobileDir
try {
    flutter run --dart-define="API_BASE_URL=$apiUrl"
} finally {
    Pop-Location
}
