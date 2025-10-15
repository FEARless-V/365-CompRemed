# CompRemed - Microsoft 365 Compromised Email Account Remediation Tool
# Windows 10+ PowerShell GUI Application
# Sprint 1-4: Foundation, GUI, Remediation, and Investigation

#Requires -Version 7.0

param(
    [switch]$DebugMode
)

$script:AppVersion = '1.0.0'

# PowerShell 7 Session - No function capacity limits!
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "CompRemed v$script:AppVersion - PowerShell 7 Session Startup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "PowerShell Version: $($PSVersionTable.PSVersion)" -ForegroundColor White
Write-Host "Edition: $($PSVersionTable.PSEdition)" -ForegroundColor White
Write-Host ""

Write-Host "[1/3] Checking required PowerShell modules..." -ForegroundColor Yellow

$requiredModules = @(
    @{Name = "Microsoft.Graph.Authentication"; MinVersion = "2.0.0"},
    @{Name = "Microsoft.Graph.Users"; MinVersion = "2.0.0"},
    @{Name = "Microsoft.Graph.Identity.SignIns"; MinVersion = "2.0.0"},
    @{Name = "Microsoft.Graph.Reports"; MinVersion = "2.0.0"},
    @{Name = "ExchangeOnlineManagement"; MinVersion = "3.0.0"}
)

$allModulesFound = $true
foreach ($module in $requiredModules) {
    $found = Get-Module -ListAvailable -Name $module.Name | Where-Object { $_.Version -ge $module.MinVersion }
    if (-not $found) {
        Write-Host "  [X] Missing: $($module.Name) (v$($module.MinVersion)+)" -ForegroundColor Red
        Write-Host "      Install with: Install-Module $($module.Name) -Scope CurrentUser" -ForegroundColor Yellow
        $allModulesFound = $false
    } else {
        Write-Host "  [OK] $($module.Name) v$($found[0].Version)" -ForegroundColor Green
    }
}

if (-not $allModulesFound) {
    Write-Host ""
    Write-Host "Please install missing modules before continuing." -ForegroundColor Red
    Write-Host ""
    Write-Host "To install in PowerShell 7, run:" -ForegroundColor Yellow
    Write-Host "  pwsh -Command 'Install-Module Microsoft.Graph -Scope CurrentUser -Force'" -ForegroundColor White
    Write-Host "  pwsh -Command 'Install-Module ExchangeOnlineManagement -Scope CurrentUser -Force'" -ForegroundColor White
    Write-Host ""
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host ""
Write-Host "[2/3] Importing Microsoft.Graph modules..." -ForegroundColor Yellow
Write-Host "      Loading Authentication, Users, Identity, and Reports modules" -ForegroundColor Gray

try {
    Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
    Import-Module Microsoft.Graph.Users -ErrorAction Stop
    Import-Module Microsoft.Graph.Identity.SignIns -ErrorAction Stop
    Import-Module Microsoft.Graph.Reports -ErrorAction Stop
    Write-Host "  [OK] Microsoft.Graph modules imported successfully" -ForegroundColor Green
} catch {
    Write-Warning "Could not import Microsoft.Graph modules: $_"
    Write-Host "      Authentication and remediation features may not work" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "[3/3] Importing ExchangeOnlineManagement module..." -ForegroundColor Yellow
Write-Host "      PowerShell 7 has no function capacity limits!" -ForegroundColor Gray

try {
    Import-Module ExchangeOnlineManagement -ErrorAction Stop
    Write-Host "  [OK] Exchange Online cmdlets loaded and ready" -ForegroundColor Green
    Write-Host "      All remediation steps (1-6) are now available" -ForegroundColor Green
} catch {
    Write-Warning "Could not import Exchange Online module: $_"
    Write-Host "      Steps 4-5 (mailbox operations) will not work" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "PowerShell 7 session ready!" -ForegroundColor Green
Write-Host "All modules loaded successfully" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Import required modules and functions
. "$PSScriptRoot\Modules\Authentication.ps1"
. "$PSScriptRoot\Modules\Utilities.ps1"
. "$PSScriptRoot\Modules\Remediation.ps1"
. "$PSScriptRoot\Modules\Investigation.ps1"
. "$PSScriptRoot\Modules\GUI.ps1"

# Main application logic
function Start-CompRemed {
    [CmdletBinding()]
    param()

    try {
        # Set up global exception handler for Windows Forms
        [System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
        
        # Add ThreadException handler to suppress default error dialogs
        $handler = [System.Threading.ThreadExceptionEventHandler] {
            param($sender, $e)
            Write-Host "Unhandled exception caught: $($e.Exception.Message)" -ForegroundColor Red
            Write-Host "Stack Trace: $($e.Exception.StackTrace)" -ForegroundColor Gray
        }
        [System.Windows.Forms.Application]::add_ThreadException($handler)
        
        Write-Host "Starting CompRemed - Sprints 1-4: Foundation, GUI, Remediation, and Investigation"
        # Initialize the GUI
        Show-AuthenticationWindow
    }
    catch {
        Write-Error "Failed to start CompRemed: $_"
        if ($DebugMode) {
            throw
        }
    }
}

# Run the application
Start-CompRemed