# Start CompRemed in PowerShell 7 with STA mode
# This launcher ensures the app runs in PowerShell 7 for best compatibility

Write-Host "Starting CompRemed in PowerShell 7..." -ForegroundColor Cyan

# Check if running in PowerShell 7
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host "Currently running PowerShell $($PSVersionTable.PSVersion)" -ForegroundColor Yellow
    Write-Host "Launching in PowerShell 7..." -ForegroundColor Yellow
    
    # Launch in PowerShell 7 with STA mode for Windows Forms
    $scriptPath = Join-Path $PSScriptRoot "CompRemed.ps1"
    
    # Check if pwsh is available
    $pwshPath = Get-Command pwsh -ErrorAction SilentlyContinue
    if (-not $pwshPath) {
        Write-Host "ERROR: PowerShell 7 (pwsh) not found in PATH" -ForegroundColor Red
        Write-Host "Please install PowerShell 7 from: https://github.com/PowerShell/PowerShell/releases/latest" -ForegroundColor Yellow
        Read-Host "Press Enter to exit"
        exit 1
    }
    
    # Launch with STA apartment state for Windows Forms compatibility
    & pwsh -sta -NoProfile -File $scriptPath
    exit
}

# Already running in PowerShell 7
Write-Host "Running in PowerShell 7 - Starting CompRemed..." -ForegroundColor Green

# Run the main script
$scriptPath = Join-Path $PSScriptRoot "CompRemed.ps1"
& $scriptPath
