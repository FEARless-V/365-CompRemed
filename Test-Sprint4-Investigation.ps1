# Test-Sprint4-Investigation.ps1
# Sprint 4: Investigation Features Testing
# Tests the investigation module and GUI integration

Write-Host "Testing Sprint 4: Investigation Features" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

# Import required modules
Write-Host "Importing modules..." -ForegroundColor Yellow
. "$PSScriptRoot\Modules\Authentication.ps1"
. "$PSScriptRoot\Modules\Remediation.ps1"
. "$PSScriptRoot\Modules\Investigation.ps1"
. "$PSScriptRoot\Modules\GUI.ps1"

Write-Host "Modules imported successfully" -ForegroundColor Yellow

# Test the full application with investigation capabilities
Write-Host "`nLaunching CompRemed with investigation capabilities..." -ForegroundColor Cyan
Write-Host "This will open the GUI. Test the following:" -ForegroundColor Yellow
Write-Host "`nREMEDIATION FEATURES:" -ForegroundColor Cyan
Write-Host "1. Authenticate with global admin credentials" -ForegroundColor White
Write-Host "2. Enter a test user email" -ForegroundColor White
Write-Host "3. Click 'Validate User' button" -ForegroundColor White
Write-Host "4. Test any remediation step buttons (1-6)" -ForegroundColor White
Write-Host "`nINVESTIGATION FEATURES (NEW):" -ForegroundColor Cyan
Write-Host "5. Click 'Run Full Investigation' button" -ForegroundColor White
Write-Host "   - Watch console for sign-in activity analysis" -ForegroundColor Gray
Write-Host "   - See audit log review" -ForegroundColor Gray
Write-Host "   - Review mailbox activity checks" -ForegroundColor Gray
Write-Host "   - View risk assessment and indicators" -ForegroundColor Gray
Write-Host "6. Click 'Export Report' button after investigation" -ForegroundColor White
Write-Host "   - JSON and Text reports will be saved to .\Reports folder" -ForegroundColor Gray
Write-Host "   - Option to open reports folder" -ForegroundColor Gray
Write-Host "`nNote: Investigation features require actual M365 connection and permissions:" -ForegroundColor Yellow
Write-Host "  - AuditLog.Read.All (for sign-in and audit logs)" -ForegroundColor Gray
Write-Host "  - Mail.Read (for mailbox activity)" -ForegroundColor Gray
Write-Host "  - User.Read.All (for user information)" -ForegroundColor Gray
Write-Host "`nClose the GUI windows when done testing." -ForegroundColor Yellow

try {
    Show-AuthenticationWindow
    Write-Host "`nGUI test completed successfully" -ForegroundColor Green
} catch {
    Write-Host "Error during GUI test: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`nSprint 4 Investigation testing complete" -ForegroundColor Green
Write-Host "`nInvestigation Functions Available:" -ForegroundColor Cyan
Write-Host "  - Get-UserSignInActivity (analyzes sign-in patterns)" -ForegroundColor White
Write-Host "  - Get-UserAuditActivity (reviews audit logs)" -ForegroundColor White
Write-Host "  - Get-UserMailboxActivity (checks inbox rules, forwarding, delegations)" -ForegroundColor White
Write-Host "  - Get-SuspiciousIndicators (calculates risk score)" -ForegroundColor White
Write-Host "  - Start-FullInvestigation (runs complete investigation)" -ForegroundColor White
Write-Host "  - Export-InvestigationReport (saves JSON and text reports)" -ForegroundColor White
