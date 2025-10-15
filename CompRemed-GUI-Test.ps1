# CompRemed - Sprint 1: GUI Test Version
# Version without full module imports for GUI testing

#Requires -Version 5.1

param(
    [switch]$DebugMode
)

# Import only the GUI module for testing
. "$PSScriptRoot\Modules\GUI.ps1"

# Main application logic - GUI only for Sprint 1
function Start-CompRemed {
    [CmdletBinding()]
    param()

    try {
        Write-Host "Starting CompRemed GUI Test - Sprint 1"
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