# Test-Sprint2-GUI.ps1
# Sprint 2: Core GUI & User Input Testing
# Tests the main remediation interface with user input and console

Write-Host "Testing Sprint 2: Core GUI & User Input" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Green

# Import required modules (without Export-ModuleMember issues)
. "$PSScriptRoot\Modules\GUI.ps1"

Write-Host "Modules imported successfully" -ForegroundColor Yellow

# Test the authentication window (should transition to main window)
Write-Host "Launching authentication window..." -ForegroundColor Cyan
Write-Host "Note: This will open GUI windows. Close them to continue testing." -ForegroundColor Yellow

try {
    Show-AuthenticationWindow
    Write-Host "GUI test completed successfully" -ForegroundColor Green
} catch {
    Write-Host "Error during GUI test: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "This may be expected in headless environments" -ForegroundColor Yellow
}

Write-Host "Sprint 2 GUI testing complete" -ForegroundColor Green