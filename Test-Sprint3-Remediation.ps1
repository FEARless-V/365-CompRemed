# Test-Sprint3-Remediation.ps1
# Sprint 3: Remediation Steps Testing
# Tests the 6 remediation functions with GUI integration

Write-Host "Testing Sprint 3: Remediation Steps Implementation" -ForegroundColor Green
Write-Host "===================================================" -ForegroundColor Green

# Import required modules
Write-Host "Importing modules..." -ForegroundColor Yellow
. "$PSScriptRoot\Modules\Authentication.ps1"
. "$PSScriptRoot\Modules\Remediation.ps1"
. "$PSScriptRoot\Modules\GUI.ps1"

Write-Host "Modules imported successfully" -ForegroundColor Yellow

# Test the full application with remediation capabilities
Write-Host "`nLaunching CompRemed with remediation capabilities..." -ForegroundColor Cyan
Write-Host "This will open the GUI. Test the following:" -ForegroundColor Yellow
Write-Host "1. Authenticate with global admin credentials" -ForegroundColor White
Write-Host "2. Enter a test user email" -ForegroundColor White
Write-Host "3. Click 'Validate User' button" -ForegroundColor White
Write-Host "4. Try each remediation step button (1-6)" -ForegroundColor White
Write-Host "5. Verify confirmation dialogs appear" -ForegroundColor White
Write-Host "6. Check console output for colored logging" -ForegroundColor White
Write-Host "`nNote: Remediation steps require actual M365 connection and permissions" -ForegroundColor Yellow
Write-Host "Close the GUI windows when done testing." -ForegroundColor Yellow

try {
    Show-AuthenticationWindow
    Write-Host "`nGUI test completed successfully" -ForegroundColor Green
} catch {
    Write-Host "Error during GUI test: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`nSprint 3 Remediation testing complete" -ForegroundColor Green
Write-Host "`nRemediation Functions Available:" -ForegroundColor Cyan
Write-Host "  - Reset-CompromisedPassword" -ForegroundColor White
Write-Host "  - Revoke-UserSessions" -ForegroundColor White
Write-Host "  - Block-UserSignIn" -ForegroundColor White
Write-Host "  - Remove-MaliciousMailboxRules" -ForegroundColor White
Write-Host "  - Remove-MailForwarding" -ForegroundColor White
Write-Host "  - Enable-UserMFA" -ForegroundColor White
