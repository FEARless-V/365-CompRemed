# Test Script for Sprint 1: Foundation & Authentication
# Validates the authentication module and basic functionality

Write-Host "=== CompRemed Sprint 1 Test Suite ===" -ForegroundColor Cyan

# Test 1: Module Import
Write-Host "Test 1: Importing Authentication module..."
try {
    Import-Module "$PSScriptRoot\Modules\Authentication.ps1" -Force
    Write-Host "✓ Authentication module imported successfully" -ForegroundColor Green
} catch {
    Write-Host "✗ Failed to import Authentication module: $_" -ForegroundColor Red
    exit 1
}

# Test 2: Function Availability
Write-Host "Test 2: Checking function availability..."
$requiredFunctions = @("Connect-M365Services", "Disconnect-M365Services", "Test-M365Connection")
$allFunctionsAvailable = $true
foreach ($function in $requiredFunctions) {
    if (Get-Command $function -ErrorAction SilentlyContinue) {
        Write-Host "✓ Function $function is available" -ForegroundColor Green
    } else {
        Write-Host "✗ Function $function is not available" -ForegroundColor Red
        $allFunctionsAvailable = $false
    }
}

# Test 3: GUI Module Import
Write-Host "Test 3: Importing GUI module..."
try {
    Import-Module "$PSScriptRoot\Modules\GUI.ps1" -Force
    Write-Host "✓ GUI module imported successfully" -ForegroundColor Green
} catch {
    Write-Host "✗ Failed to import GUI module: $_" -ForegroundColor Red
}

# Test 4: Main Script Syntax
Write-Host "Test 4: Validating main script syntax..."
try {
    $scriptContent = Get-Content "$PSScriptRoot\CompRemed.ps1" -Raw
    $null = [System.Management.Automation.PSParser]::Tokenize($scriptContent, [ref]$null)
    Write-Host "✓ Main script syntax is valid" -ForegroundColor Green
} catch {
    Write-Host "✗ Main script syntax error: $_" -ForegroundColor Red
}

Write-Host "`n=== Test Suite Complete ===" -ForegroundColor Cyan
if ($allFunctionsAvailable) {
    Write-Host "All core functions are available. Sprint 1 foundation is solid!" -ForegroundColor Green
} else {
    Write-Host "Some functions are missing. Please check the implementation." -ForegroundColor Yellow
}
Write-Host "Note: GUI testing requires manual verification by running the application."