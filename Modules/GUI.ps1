# GUI Module for CompRemed
# Sprint 1: Basic authentication window
# Sprint 2: Main remediation interface with user input and console

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$global:AuthForm = $null
$global:MainForm = $null
$global:StatusLabel = $null
$global:ConsoleTextBox = $null
$global:UserEmailTextBox = $null

function Show-AuthenticationWindow {
    [CmdletBinding()]
    param()

    # Create authentication form
    $global:AuthForm = New-Object System.Windows.Forms.Form
    $global:AuthForm.Text = "CompRemed - M365 Compromised Account Remediation"
    $global:AuthForm.Size = New-Object System.Drawing.Size(550, 400)
    $global:AuthForm.StartPosition = "CenterScreen"
    $global:AuthForm.FormBorderStyle = "FixedDialog"
    $global:AuthForm.MaximizeBox = $false

    # Title/Header
    $titleLabel = New-Object System.Windows.Forms.Label
    $titleLabel.Text = "CompRemed - Compromised Account Remediation Tool"
    $titleLabel.Location = New-Object System.Drawing.Point(20, 15)
    $titleLabel.Size = New-Object System.Drawing.Size(500, 25)
    $titleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
    $titleLabel.ForeColor = [System.Drawing.Color]::DarkBlue

    # Description
    $descLabel = New-Object System.Windows.Forms.Label
    $descLabel.Text = "PowerShell 7 GUI tool for responding to compromised Microsoft 365 email accounts.`nProvides automated remediation steps and investigation capabilities."
    $descLabel.Location = New-Object System.Drawing.Point(20, 45)
    $descLabel.Size = New-Object System.Drawing.Size(500, 40)
    $descLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9)

    # Authentication section header
    $authHeader = New-Object System.Windows.Forms.Label
    $authHeader.Text = "Authentication Required"
    $authHeader.Location = New-Object System.Drawing.Point(20, 95)
    $authHeader.Size = New-Object System.Drawing.Size(500, 20)
    $authHeader.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)

    # Login instructions
    $loginInstr = New-Object System.Windows.Forms.Label
    $loginInstr.Text = "Login with Global Administrator or Security Administrator credentials:"
    $loginInstr.Location = New-Object System.Drawing.Point(20, 120)
    $loginInstr.Size = New-Object System.Drawing.Size(500, 20)
    $loginInstr.Font = New-Object System.Drawing.Font("Segoe UI", 9)

    # Admin UPN label
    $adminLabel = New-Object System.Windows.Forms.Label
    $adminLabel.Text = "Admin UPN:"
    $adminLabel.Location = New-Object System.Drawing.Point(20, 150)
    $adminLabel.Size = New-Object System.Drawing.Size(100, 20)

    # Admin UPN text box
    $global:AdminUPNTextBox = New-Object System.Windows.Forms.TextBox
    $global:AdminUPNTextBox.Location = New-Object System.Drawing.Point(120, 148)
    $global:AdminUPNTextBox.Size = New-Object System.Drawing.Size(400, 20)
    $global:AdminUPNTextBox.Font = New-Object System.Drawing.Font("Consolas", 10)
    $global:AdminUPNTextBox.Text = ""  # Start empty; no prefilled email
    
    # Add Enter key handler to trigger Connect button
    $global:AdminUPNTextBox.Add_KeyDown({
        param($sender, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
            Connect-ButtonClick
            $e.Handled = $true
            $e.SuppressKeyPress = $true
        }
    })

    # Connect button (use global ref so we can disable/enable reliably)
    $global:ConnectButton = New-Object System.Windows.Forms.Button
    $global:ConnectButton.Text = "Connect to M365"
    $global:ConnectButton.Location = New-Object System.Drawing.Point(120, 180)
    $global:ConnectButton.Size = New-Object System.Drawing.Size(140, 30)
    $global:ConnectButton.BackColor = [System.Drawing.Color]::LightGreen
    $global:ConnectButton.Add_Click({ Connect-ButtonClick })
    # Make Enter key trigger Connect button
    $global:AuthForm.AcceptButton = $global:ConnectButton

    # Close button
    $closeButton = New-Object System.Windows.Forms.Button
    $closeButton.Text = "Cancel"
    $closeButton.Location = New-Object System.Drawing.Point(270, 180)
    $closeButton.Size = New-Object System.Drawing.Size(100, 30)
    $closeButton.Add_Click({ $global:AuthForm.Close() })

    # Connection indicators section
    $indicatorHeader = New-Object System.Windows.Forms.Label
    $indicatorHeader.Text = "Connection Status"
    $indicatorHeader.Location = New-Object System.Drawing.Point(20, 225)
    $indicatorHeader.Size = New-Object System.Drawing.Size(500, 20)
    $indicatorHeader.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)

    # Microsoft Graph indicator
    $global:AuthGraphLabel = New-Object System.Windows.Forms.Label
    $global:AuthGraphLabel.Text = "Microsoft Graph:"
    $global:AuthGraphLabel.Location = New-Object System.Drawing.Point(40, 250)
    $global:AuthGraphLabel.Size = New-Object System.Drawing.Size(150, 20)

    $global:AuthGraphStatus = New-Object System.Windows.Forms.Label
    $global:AuthGraphStatus.Text = "[Disconnected]"
    $global:AuthGraphStatus.Location = New-Object System.Drawing.Point(190, 250)
    $global:AuthGraphStatus.Size = New-Object System.Drawing.Size(300, 20)
    $global:AuthGraphStatus.ForeColor = [System.Drawing.Color]::Gray
    $global:AuthGraphStatus.Font = New-Object System.Drawing.Font("Consolas", 9)

    # Exchange Online indicator
    $global:AuthExchangeLabel = New-Object System.Windows.Forms.Label
    $global:AuthExchangeLabel.Text = "Exchange Online:"
    $global:AuthExchangeLabel.Location = New-Object System.Drawing.Point(40, 275)
    $global:AuthExchangeLabel.Size = New-Object System.Drawing.Size(150, 20)

    $global:AuthExchangeStatus = New-Object System.Windows.Forms.Label
    $global:AuthExchangeStatus.Text = "[Disconnected]"
    $global:AuthExchangeStatus.Location = New-Object System.Drawing.Point(190, 275)
    $global:AuthExchangeStatus.Size = New-Object System.Drawing.Size(300, 20)
    $global:AuthExchangeStatus.ForeColor = [System.Drawing.Color]::Gray
    $global:AuthExchangeStatus.Font = New-Object System.Drawing.Font("Consolas", 9)

    # Status label
    $global:StatusLabel = New-Object System.Windows.Forms.Label
    $global:StatusLabel.Text = "Ready to connect..."
    $global:StatusLabel.Location = New-Object System.Drawing.Point(20, 310)
    $global:StatusLabel.Size = New-Object System.Drawing.Size(500, 40)
    $global:StatusLabel.ForeColor = [System.Drawing.Color]::DarkGray
    $global:StatusLabel.BorderStyle = "FixedSingle"
    $global:StatusLabel.TextAlign = "MiddleLeft"

    # Add controls to form
    $global:AuthForm.Controls.AddRange(@(
        $titleLabel, $descLabel, 
        $authHeader, $loginInstr, 
        $adminLabel, $global:AdminUPNTextBox, 
        $global:ConnectButton, $closeButton,
        $indicatorHeader, 
        $global:AuthGraphLabel, $global:AuthGraphStatus,
        $global:AuthExchangeLabel, $global:AuthExchangeStatus,
        $global:StatusLabel
    ))

    # Show the form and check result
    $result = $global:AuthForm.ShowDialog()
    
    # If authentication was successful, show main window
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        Show-MainRemediationWindow
    }
}

function Connect-ButtonClick {
    $adminUPN = $global:AdminUPNTextBox.Text.Trim()
    if ([string]::IsNullOrEmpty($adminUPN)) {
        $global:StatusLabel.Text = "Please enter the Global Admin UPN."
        $global:StatusLabel.ForeColor = [System.Drawing.Color]::Red
        return
    }

    # Basic email validation
        if (-not (Test-EmailFormat -Email $adminUPN)) {
        $global:StatusLabel.Text = "Invalid email format. Please enter a valid UPN."
        $global:StatusLabel.ForeColor = [System.Drawing.Color]::Red
        return
    }

    # Disable the connect button to prevent multiple clicks
    if ($global:ConnectButton) {
        $global:ConnectButton.Enabled = $false
    }

    $global:StatusLabel.Text = "Initiating connection... Browser windows may open for authentication."
    $global:StatusLabel.ForeColor = [System.Drawing.Color]::Blue
    $global:AuthGraphStatus.Text = "[Connecting...]"
    $global:AuthGraphStatus.ForeColor = [System.Drawing.Color]::Orange
    $global:AuthExchangeStatus.Text = "[Pending...]"
    $global:AuthExchangeStatus.ForeColor = [System.Drawing.Color]::Gray
    $global:AuthForm.Refresh()
    
    # Allow UI to update
    [System.Windows.Forms.Application]::DoEvents()

    try {
        # Call the actual authentication function (this may take time with browser auth)
        # DoEvents is called within Connect-M365Services to keep UI responsive
        $result = Connect-M365Services -AdminUPN $adminUPN
        
        # Allow UI to process any pending events
        [System.Windows.Forms.Application]::DoEvents()
        
        if ($result) {
            # Check Microsoft Graph connection
            $graphContext = Get-MgContext -ErrorAction SilentlyContinue
            if ($graphContext) {
                $global:AuthGraphStatus.Text = "[Connected] $($graphContext.Account)"
                $global:AuthGraphStatus.ForeColor = [System.Drawing.Color]::Green
                
                # Only check Global Admin if Graph is connected
                $isGlobalAdmin = Test-GlobalAdminRole
                $global:IsGlobalAdmin = $isGlobalAdmin
            } else {
                $global:AuthGraphStatus.Text = "[Failed]"
                $global:AuthGraphStatus.ForeColor = [System.Drawing.Color]::Red
                $global:IsGlobalAdmin = $false
            }
            
            # Check Exchange Online connection using robust method
            $exoStatus = Get-ExchangeConnectionStatus
            if ($exoStatus.Connected) {
                $global:AuthExchangeStatus.Text = "[Connected] $($exoStatus.ComputerName)"
                $global:AuthExchangeStatus.ForeColor = [System.Drawing.Color]::Green
            } else {
                $global:AuthExchangeStatus.Text = "[Not Connected]"
                $global:AuthExchangeStatus.ForeColor = [System.Drawing.Color]::Orange
            }
            
            # Store connection status globally
            $global:IsConnected = $true
            $global:ConnectedUser = $adminUPN
            $global:GraphConnected = ($graphContext -ne $null)
            $global:ExchangeConnected = $exoStatus.Connected
            
            $global:StatusLabel.Text = "Connected successfully! Opening main interface..."
            $global:StatusLabel.ForeColor = [System.Drawing.Color]::Green
            $global:AuthForm.Refresh()

            # Use a timer to close the auth window after a brief delay (non-blocking)
            $global:AuthCloseTimer = New-Object System.Windows.Forms.Timer
            $global:AuthCloseTimer.Interval = 1500  # 1.5 seconds
            $global:AuthCloseTimer.Add_Tick({
                try {
                    if ($global:AuthForm) {
                        $global:AuthForm.DialogResult = [System.Windows.Forms.DialogResult]::OK
                        $global:AuthForm.Close()
                    }
                    $this.Stop()
                    $this.Dispose()
                } catch {
                    # Silently handle any disposal errors
                }
            })
            $global:AuthCloseTimer.Start()
        }
        else {
            $global:StatusLabel.Text = "Authentication failed. Check credentials and try again."
            $global:StatusLabel.ForeColor = [System.Drawing.Color]::Red
            $global:AuthGraphStatus.Text = "[Failed]"
            $global:AuthGraphStatus.ForeColor = [System.Drawing.Color]::Red
            $global:AuthExchangeStatus.Text = "[Failed]"
            $global:AuthExchangeStatus.ForeColor = [System.Drawing.Color]::Red
            
            # Re-enable the connect button
            if ($global:ConnectButton) {
                $global:ConnectButton.Enabled = $true
            }
        }
    }
    catch {
        # Stop any running timer
        if ($global:AuthCloseTimer) {
            try {
                $global:AuthCloseTimer.Stop()
                $global:AuthCloseTimer.Dispose()
            } catch {
                # Ignore timer cleanup errors
            }
        }
        
        $global:StatusLabel.Text = "Error: $($_.Exception.Message)"
        $global:StatusLabel.ForeColor = [System.Drawing.Color]::Red
        $global:AuthGraphStatus.Text = "[Error]"
        $global:AuthGraphStatus.ForeColor = [System.Drawing.Color]::Red
        $global:AuthExchangeStatus.Text = "[Error]"
        $global:AuthExchangeStatus.ForeColor = [System.Drawing.Color]::Red
        
        # Re-enable the connect button
        if ($global:ConnectButton) {
            $global:ConnectButton.Enabled = $true
        }
        
        # Show error dialog
        [System.Windows.Forms.MessageBox]::Show(
            "Authentication failed:`n`n$($_.Exception.Message)`n`nPlease check your credentials and network connection.",
            "Authentication Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

function Show-MainRemediationWindow {
    [CmdletBinding()]
    param()

    # Create main remediation form
    $global:MainForm = New-Object System.Windows.Forms.Form
    $global:MainForm.Text = "CompRemed - M365 Remediation & Investigation"
    $global:MainForm.Size = New-Object System.Drawing.Size(1000, 650)
    $global:MainForm.StartPosition = "CenterScreen"
    $global:MainForm.FormBorderStyle = "Sizable"
    $global:MainForm.MinimizeBox = $true
    $global:MainForm.MinimumSize = New-Object System.Drawing.Size(1000, 650)

    # Connection Status Bar at the top
    $connectionPanel = New-Object System.Windows.Forms.Panel
    $connectionPanel.Location = New-Object System.Drawing.Point(0, 0)
    $connectionPanel.Size = New-Object System.Drawing.Size(1000, 30)
    $connectionPanel.BackColor = [System.Drawing.Color]::FromArgb(240, 240, 240)
    $connectionPanel.BorderStyle = "FixedSingle"
    # Anchor connection bar left/right so it stretches on resize
    $connectionPanel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right

    # Microsoft Graph indicator
    $global:MainGraphLabel = New-Object System.Windows.Forms.Label
    $global:MainGraphLabel.Text = "Graph:"
    $global:MainGraphLabel.Location = New-Object System.Drawing.Point(10, 6)
    $global:MainGraphLabel.Size = New-Object System.Drawing.Size(50, 18)
    $global:MainGraphLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)

    $global:MainGraphStatus = New-Object System.Windows.Forms.Label
    $global:MainGraphStatus.Location = New-Object System.Drawing.Point(60, 6)
    $global:MainGraphStatus.Size = New-Object System.Drawing.Size(120, 18)
    $global:MainGraphStatus.Font = New-Object System.Drawing.Font("Consolas", 8)
    
    # Exchange Online indicator
    $global:MainExchangeLabel = New-Object System.Windows.Forms.Label
    $global:MainExchangeLabel.Text = "Exchange:"
    $global:MainExchangeLabel.Location = New-Object System.Drawing.Point(190, 6)
    $global:MainExchangeLabel.Size = New-Object System.Drawing.Size(70, 18)
    $global:MainExchangeLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)

    $global:MainExchangeStatus = New-Object System.Windows.Forms.Label
    $global:MainExchangeStatus.Location = New-Object System.Drawing.Point(260, 6)
    $global:MainExchangeStatus.Size = New-Object System.Drawing.Size(120, 18)
    $global:MainExchangeStatus.Font = New-Object System.Drawing.Font("Consolas", 8)

    # Logged in user indicator with Global Admin badge
    $loggedInLabel = New-Object System.Windows.Forms.Label
    if ($null -eq $global:IsGlobalAdmin) {
        $global:IsGlobalAdmin = $false
    }
    $adminBadge = if ($global:IsGlobalAdmin -eq $true) { " [GA]" } else { "" }
    $loggedInLabel.Text = "User: $($global:ConnectedUser)$adminBadge"
    $loggedInLabel.Location = New-Object System.Drawing.Point(390, 6)
    $loggedInLabel.Size = New-Object System.Drawing.Size(595, 18)
    $loggedInLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
    $loggedInLabel.TextAlign = "MiddleRight"
    # Stretch this across the remaining width
    $loggedInLabel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
    if ($global:IsGlobalAdmin -eq $true) {
        $loggedInLabel.ForeColor = [System.Drawing.Color]::DarkGreen
    } else {
        $loggedInLabel.ForeColor = [System.Drawing.Color]::DarkOrange
    }

    # Update connection status indicators using robust checks
    $graphContext = Get-MgContext -ErrorAction SilentlyContinue
    if ($graphContext) {
        $global:MainGraphStatus.Text = "[Connected]"
        $global:MainGraphStatus.ForeColor = [System.Drawing.Color]::Green
    } else {
        $global:MainGraphStatus.Text = "[Disconnected]"
        $global:MainGraphStatus.ForeColor = [System.Drawing.Color]::Red
    }
    
    # Use robust Exchange connection check
    $exoStatus = Get-ExchangeConnectionStatus
    if ($exoStatus.Connected) {
        $global:MainExchangeStatus.Text = "[Connected]"
        $global:MainExchangeStatus.ForeColor = [System.Drawing.Color]::Green
    } else {
        $global:MainExchangeStatus.Text = "[Not Connected]"
        $global:MainExchangeStatus.ForeColor = [System.Drawing.Color]::Orange
    }

    $connectionPanel.Controls.AddRange(@(
        $global:MainGraphLabel, $global:MainGraphStatus,
        $global:MainExchangeLabel, $global:MainExchangeStatus,
        $loggedInLabel
    ))

    # User email section (moved down to make room for connection bar)
    $userEmailLabel = New-Object System.Windows.Forms.Label
    $userEmailLabel.Text = "Compromised User Email:"
    $userEmailLabel.Location = New-Object System.Drawing.Point(20, 45)
    $userEmailLabel.Size = New-Object System.Drawing.Size(150, 20)

    $global:UserEmailTextBox = New-Object System.Windows.Forms.TextBox
    $global:UserEmailTextBox.Location = New-Object System.Drawing.Point(170, 43)
    $global:UserEmailTextBox.Size = New-Object System.Drawing.Size(250, 20)
    # Allow the email box to grow with the window width
    $global:UserEmailTextBox.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right

    $validateButton = New-Object System.Windows.Forms.Button
    $validateButton.Text = "Validate User"
    $validateButton.Location = New-Object System.Drawing.Point(430, 41)
    $validateButton.Size = New-Object System.Drawing.Size(100, 25)
    $validateButton.Add_Click({ Validate-UserButtonClick })

    # Remediation steps buttons (2x3 grid) - Reordered: 1=Block, 2=Revoke, 3=Reset
    $step1Button = New-Object System.Windows.Forms.Button
    $step1Button.Text = "Step 1: Block Sign-in"
    $step1Button.Location = New-Object System.Drawing.Point(20, 85)
    $step1Button.Size = New-Object System.Drawing.Size(180, 40)
    $step1Button.Add_Click({ Remediation-StepClick -StepNumber 1 })

    $step2Button = New-Object System.Windows.Forms.Button
    $step2Button.Text = "Step 2: Revoke Sessions"
    $step2Button.Location = New-Object System.Drawing.Point(210, 85)
    $step2Button.Size = New-Object System.Drawing.Size(180, 40)
    $step2Button.Add_Click({ Remediation-StepClick -StepNumber 2 })

    $step3Button = New-Object System.Windows.Forms.Button
    $step3Button.Text = "Step 3: Reset Password"
    $step3Button.Location = New-Object System.Drawing.Point(400, 85)
    $step3Button.Size = New-Object System.Drawing.Size(180, 40)
    $step3Button.Add_Click({ Remediation-StepClick -StepNumber 3 })

    $step4Button = New-Object System.Windows.Forms.Button
    $step4Button.Text = "Step 4: Clear Mailbox Rules"
    $step4Button.Location = New-Object System.Drawing.Point(20, 135)
    $step4Button.Size = New-Object System.Drawing.Size(180, 40)
    $step4Button.Add_Click({ Remediation-StepClick -StepNumber 4 })

    $step5Button = New-Object System.Windows.Forms.Button
    $step5Button.Text = "Step 5: Remove Forwarding"
    $step5Button.Location = New-Object System.Drawing.Point(210, 135)
    $step5Button.Size = New-Object System.Drawing.Size(180, 40)
    $step5Button.Add_Click({ Remediation-StepClick -StepNumber 5 })

    $step6Button = New-Object System.Windows.Forms.Button
    $step6Button.Text = "Step 6: Enable MFA"
    $step6Button.Location = New-Object System.Drawing.Point(400, 135)
    $step6Button.Size = New-Object System.Drawing.Size(180, 40)
    $step6Button.Add_Click({ Remediation-StepClick -StepNumber 6 })

    # Investigation buttons
    $investigateButton = New-Object System.Windows.Forms.Button
    $investigateButton.Text = "Run Full Investigation"
    # Move and shrink to avoid overlapping with Export
    $investigateButton.Location = New-Object System.Drawing.Point(600, 85)
    $investigateButton.Size = New-Object System.Drawing.Size(140, 40)
    $investigateButton.BackColor = [System.Drawing.Color]::LightBlue
    $investigateButton.Add_Click({ Run-FullInvestigationClick })
    # Keep this on the right side when resizing
    $investigateButton.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right

    $exportButton = New-Object System.Windows.Forms.Button
    $exportButton.Text = "Export Report"
    # Position to the right of Investigation
    $exportButton.Location = New-Object System.Drawing.Point(750, 85)
    $exportButton.Size = New-Object System.Drawing.Size(110, 40)
    $exportButton.BackColor = [System.Drawing.Color]::LightGreen
    $exportButton.Add_Click({ Export-ReportClick })
    $exportButton.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
    
    $global:EmailButton = New-Object System.Windows.Forms.Button
    $global:EmailButton.Text = "Email Report"
    # Position to the right edge within 1000px form
    $global:EmailButton.Location = New-Object System.Drawing.Point(865, 85)
    $global:EmailButton.Size = New-Object System.Drawing.Size(110, 40)
    $global:EmailButton.BackColor = [System.Drawing.Color]::LightCoral
    $global:EmailButton.Add_Click({ Email-ReportClick })
    $global:EmailButton.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right

    # Email Configuration Section
    $emailSectionLabel = New-Object System.Windows.Forms.Label
    $emailSectionLabel.Text = "Email Report To:"
    # Align with the right-side controls
    $emailSectionLabel.Location = New-Object System.Drawing.Point(600, 135)
    $emailSectionLabel.Size = New-Object System.Drawing.Size(110, 20)
    $emailSectionLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    
    $toEmailLabel = New-Object System.Windows.Forms.Label
    $toEmailLabel.Text = "To:"
    $toEmailLabel.Location = New-Object System.Drawing.Point(600, 158)
    $toEmailLabel.Size = New-Object System.Drawing.Size(30, 20)
    
    $global:ToEmailTextBox = New-Object System.Windows.Forms.TextBox
    $global:ToEmailTextBox.Location = New-Object System.Drawing.Point(630, 155)
    $global:ToEmailTextBox.Size = New-Object System.Drawing.Size(350, 22)
    $global:ToEmailTextBox.PlaceholderText = "supervisor@domain.com"
    $global:ToEmailTextBox.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
    
    $ccEmailLabel = New-Object System.Windows.Forms.Label
    $ccEmailLabel.Text = "CC:"
    $ccEmailLabel.Location = New-Object System.Drawing.Point(600, 183)
    $ccEmailLabel.Size = New-Object System.Drawing.Size(30, 20)
    
    $global:CcEmailTextBox = New-Object System.Windows.Forms.TextBox
    $global:CcEmailTextBox.Location = New-Object System.Drawing.Point(630, 180)
    $global:CcEmailTextBox.Size = New-Object System.Drawing.Size(350, 22)
    $global:CcEmailTextBox.PlaceholderText = "optional@domain.com"
    $global:CcEmailTextBox.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right

    # Status label
    $statusLabel = New-Object System.Windows.Forms.Label
    $statusLabel.Text = "Ready for remediation and investigation"
    $statusLabel.Location = New-Object System.Drawing.Point(20, 210)
    $statusLabel.Size = New-Object System.Drawing.Size(740, 20)
    $statusLabel.ForeColor = [System.Drawing.Color]::Green
    $statusLabel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right

    # PowerShell Console section
    $consoleLabel = New-Object System.Windows.Forms.Label
    $consoleLabel.Text = "PowerShell Console Output:"
    $consoleLabel.Location = New-Object System.Drawing.Point(20, 235)
    $consoleLabel.Size = New-Object System.Drawing.Size(200, 20)

    $global:ConsoleTextBox = New-Object System.Windows.Forms.RichTextBox
    $global:ConsoleTextBox.Location = New-Object System.Drawing.Point(20, 255)
    $global:ConsoleTextBox.Size = New-Object System.Drawing.Size(955, 295)
    $global:ConsoleTextBox.BackColor = [System.Drawing.Color]::Black
    $global:ConsoleTextBox.ForeColor = [System.Drawing.Color]::Green
    $global:ConsoleTextBox.Font = New-Object System.Drawing.Font("Consolas", 9)
    $global:ConsoleTextBox.ReadOnly = $true
    # Let the console expand with the window
    $global:ConsoleTextBox.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right -bor [System.Windows.Forms.AnchorStyles]::Bottom
    $global:ConsoleTextBox.Text = @"
========================================
CompRemed - PowerShell 7 Session
========================================
PowerShell v$($PSVersionTable.PSVersion) ($($PSVersionTable.PSEdition))
Session initialized: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
Running as: $env:USERNAME

Microsoft Graph: READY
Exchange Online: READY
No function capacity limits!

This console shows real-time PowerShell execution
Each button executes commands in THIS session
All remediation steps (1-6) are available
Text is selectable and copyable

========================================

"@

    # Copy console button
    $copyConsoleButton = New-Object System.Windows.Forms.Button
    $copyConsoleButton.Text = "Copy Console"
    $copyConsoleButton.Location = New-Object System.Drawing.Point(645, 560)
    $copyConsoleButton.Size = New-Object System.Drawing.Size(110, 30)
    $copyConsoleButton.Add_Click({ 
        if ($global:ConsoleTextBox.Text.Length -gt 0) {
            [System.Windows.Forms.Clipboard]::SetText($global:ConsoleTextBox.Text)
            Write-ToConsole "[Console output copied to clipboard]" "Success"
        }
    })
    $copyConsoleButton.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Right

    # Clear console button
    $clearConsoleButton = New-Object System.Windows.Forms.Button
    $clearConsoleButton.Text = "Clear Console"
    $clearConsoleButton.Location = New-Object System.Drawing.Point(760, 560)
    $clearConsoleButton.Size = New-Object System.Drawing.Size(105, 30)
    $clearConsoleButton.Add_Click({ $global:ConsoleTextBox.Clear(); $global:ConsoleTextBox.Text = "Console cleared.`r`n" })
    $clearConsoleButton.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Right

    # Disconnect button
    $global:DisconnectButton = New-Object System.Windows.Forms.Button
    $global:DisconnectButton.Text = "Disconnect"
    $global:DisconnectButton.Location = New-Object System.Drawing.Point(870, 560)
    $global:DisconnectButton.Size = New-Object System.Drawing.Size(105, 30)
    $global:DisconnectButton.Add_Click({ Disconnect-Services })
    $global:DisconnectButton.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Right

    # Add controls to form
    $global:MainForm.Controls.AddRange(@(
        $connectionPanel,
        $userEmailLabel, $global:UserEmailTextBox, $validateButton,
        $step1Button, $step2Button, $step3Button, $step4Button, $step5Button, $step6Button,
        $investigateButton, $exportButton, $global:EmailButton,
        $emailSectionLabel, $toEmailLabel, $global:ToEmailTextBox, $ccEmailLabel, $global:CcEmailTextBox,
        $statusLabel, $consoleLabel, $global:ConsoleTextBox, $copyConsoleButton, $clearConsoleButton, $global:DisconnectButton
    ))

    # Load saved email configuration
        $emailCfg = Load-EmailConfig
        if ($emailCfg) {
            $global:ToEmailTextBox.Text = $emailCfg.ToEmail
            $global:CcEmailTextBox.Text = $emailCfg.CcEmail
        }
    
    # Check email permissions and update button state
    Check-EmailPermission

    # Show the form
    [System.Windows.Forms.Application]::Run($global:MainForm)
}

function Validate-UserButtonClick {
    $userEmail = $global:UserEmailTextBox.Text.Trim()
    if ([string]::IsNullOrEmpty($userEmail)) {
        Write-ToConsole "Error: Please enter a user email address." "Error"
        return
    }

    Write-ToConsole "`n========================================" "Info"
    Write-ToConsole "USER VALIDATION - INITIATED" "Info"
    Write-ToConsole "========================================" "Info"

    # Basic email validation
    Write-ToConsole "Validating email format..." "Info"
    if (-not (Test-EmailFormat -Email $userEmail)) {
        Write-ToConsole "Error: Invalid email format." "Error"
        Write-ToConsole "Format must be: user@domain.com" "Error"
        return
    }
    Write-ToConsole "[OK] Email format is valid" "Success"

    Write-ToConsole "Checking user existence in Microsoft 365..." "Info"
    Write-ToConsole "Target User: $userEmail" "Info"
    
    try {
        # Try to get user from Microsoft Graph
        $user = Get-MgUser -UserId $userEmail -ErrorAction Stop
        Write-ToConsole "[OK] User found in Microsoft 365" "Success"
        Write-ToConsole "Display Name: $($user.DisplayName)" "Info"
        Write-ToConsole "User Principal Name: $($user.UserPrincipalName)" "Info"
        Write-ToConsole "Account Enabled: $($user.AccountEnabled)" "Info"
        Write-ToConsole "User ID: $($user.Id)" "Info"
    }
    catch {
        Write-ToConsole "[WARNING] Could not verify user (may need authentication)" "Warning"
        Write-ToConsole "Message: $($_.Exception.Message)" "Warning"
    }
    
    Write-ToConsole "========================================" "Info"
    Write-ToConsole "User validation completed`n" "Info"
}

function Remediation-StepClick {
    param([int]$StepNumber)

    $userEmail = $global:UserEmailTextBox.Text.Trim()
    if ([string]::IsNullOrEmpty($userEmail)) {
        Write-ToConsole "Error: Please enter and validate a user email first." "Error"
        return
    }

    Write-ToConsole "`n========================================" "Info"
    Write-ToConsole "REMEDIATION STEP $StepNumber - INITIATED" "Info"
    Write-ToConsole "========================================" "Info"
    Write-ToConsole "Target User: $userEmail" "Info"
    Write-ToConsole "Timestamp: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" "Info"
    Write-ToConsole "Executed By: $env:USERNAME" "Info"

    # Create callback for remediation functions to log to console
    $logCallback = {
        param($Message, $Level)
        Write-ToConsole $Message $Level
    }

    try {
        $result = $false
        switch ($StepNumber) {
            1 { 
                Write-ToConsole "Step 1: Block User Sign-In"
                $result = Block-UserSignIn -UserEmail $userEmail -LogCallback $logCallback
            }
            2 { 
                Write-ToConsole "Step 2: Revoke Active Sessions"
                $result = Revoke-UserSessions -UserEmail $userEmail -LogCallback $logCallback
            }
            3 { 
                Write-ToConsole "Step 3: Reset Password"
                $result = Reset-CompromisedPassword -UserEmail $userEmail -LogCallback $logCallback
            }
            4 { 
                Write-ToConsole "Step 4: Remove Mailbox Rules"
                $result = Remove-MaliciousMailboxRules -UserEmail $userEmail -LogCallback $logCallback
            }
            5 { 
                Write-ToConsole "Step 5: Remove Mail Forwarding"
                $result = Remove-MailForwarding -UserEmail $userEmail -LogCallback $logCallback
            }
            6 { 
                Write-ToConsole "Step 6: Enable MFA"
                $result = Enable-UserMFA -UserEmail $userEmail -LogCallback $logCallback
            }
        }
        
        if ($result) {
            Write-ToConsole "`n[OK] Step $StepNumber completed successfully!" "Success"
            Write-ToConsole "Result: SUCCESS" "Success"
        }
        else {
            Write-ToConsole "`n[!!] Step $StepNumber was cancelled or failed." "Warning"
            Write-ToConsole "Result: CANCELLED/FAILED" "Warning"
        }
    }
    catch {
        Write-ToConsole "`n[ERROR] Exception in Step $StepNumber" "Error"
        Write-ToConsole "Error Message: $($_.Exception.Message)" "Error"
        Write-ToConsole "Error Type: $($_.Exception.GetType().Name)" "Error"
        if ($_.ScriptStackTrace) {
            Write-ToConsole "Stack Trace: $($_.ScriptStackTrace)" "Error"
        }
    }
    
    Write-ToConsole "========================================" "Info"
    Write-ToConsole "Step $StepNumber execution completed at $(Get-Date -Format 'HH:mm:ss')`n" "Info"
}

function Write-ToConsole {
    param(
        [string]$Message,
        [string]$Level = "Info"
    )

    $timestamp = Get-Date -Format "HH:mm:ss"
    
    # Set color based on level
    $color = switch ($Level) {
        "Success" { [System.Drawing.Color]::LimeGreen }
        "Error" { [System.Drawing.Color]::Red }
        "Warning" { [System.Drawing.Color]::Yellow }
        default { [System.Drawing.Color]::Green }
    }
    
    # Save current selection
    $start = $global:ConsoleTextBox.TextLength
    
    # Append text
    $global:ConsoleTextBox.AppendText("[$timestamp] $Message`r`n")
    
    # Color the new text
    $global:ConsoleTextBox.Select($start, $global:ConsoleTextBox.TextLength - $start)
    $global:ConsoleTextBox.SelectionColor = $color
    
    # Reset selection and scroll
    $global:ConsoleTextBox.Select($global:ConsoleTextBox.TextLength, 0)
    $global:ConsoleTextBox.ScrollToCaret()
}

function Run-FullInvestigationClick {
    $userEmail = $global:UserEmailTextBox.Text.Trim()
    if ([string]::IsNullOrEmpty($userEmail)) {
        Write-ToConsole "Error: Please enter and validate a user email first." "Error"
        return
    }

    Write-ToConsole "`n========================================" "Info"
    Write-ToConsole "  STARTING FULL INVESTIGATION" "Info"
    Write-ToConsole "========================================" "Info"

    # Create callback for investigation functions and capture console output
    $global:ConsoleLog = @()
    $logCallback = {
        param($Message, $Level)
        Write-ToConsole $Message $Level
        # Capture to console log array
        $global:ConsoleLog += @{
            Timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
            Level = $Level
            Message = $Message
        }
    }

    try {
        # Clear previous console log
        $global:ConsoleLog = @()
        
        # Run full investigation
        $global:LastInvestigationData = Start-FullInvestigation -UserEmail $userEmail -LogCallback $logCallback
        
        # Add console log to investigation data
        if ($global:LastInvestigationData) {
            $global:LastInvestigationData.ConsoleLog = $global:ConsoleLog
        }
        
        Write-ToConsole "`n[OK] Investigation completed! Use 'Export Report' to save results." "Success"
    }
    catch {
        Write-ToConsole "ERROR during investigation: $($_.Exception.Message)" "Error"
    }
}

function Export-ReportClick {
    if (-not $global:LastInvestigationData) {
        Write-ToConsole "No investigation data available. Run an investigation first." "Warning"
        [System.Windows.Forms.MessageBox]::Show(
            "No investigation data to export.`n`nPlease run a full investigation first by clicking 'Run Full Investigation'.",
            "No Data",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }

    # Create callback for export function
    $logCallback = {
        param($Message, $Level)
        Write-ToConsole $Message $Level
    }

    try {
        # Export the report
        $reportFiles = Export-InvestigationReport -InvestigationData $global:LastInvestigationData -LogCallback $logCallback
        
        if ($reportFiles) {
            $message = "Reports exported successfully!`n`nJSON Report:`n$($reportFiles.JSONReport)`n`nText Summary:`n$($reportFiles.TextReport)`n`nWould you like to open the reports folder?"
            $result = [System.Windows.Forms.MessageBox]::Show(
                $message,
                "Export Complete",
                [System.Windows.Forms.MessageBoxButtons]::YesNo,
                [System.Windows.Forms.MessageBoxIcon]::Information)
            
            if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
                Start-Process "explorer.exe" -ArgumentList "/select,`"$($reportFiles.TextReport)`""
            }
        }
    }
    catch {
        Write-ToConsole "ERROR exporting report: $($_.Exception.Message)" "Error"
    }
}

function Email-ReportClick {
    if (-not $global:LastInvestigationData) {
        Write-ToConsole "No investigation data available. Run an investigation first." "Warning"
        [System.Windows.Forms.MessageBox]::Show(
            "No investigation data to email.`n`nPlease run a full investigation first by clicking 'Run Full Investigation'.",
            "No Data",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    # Get email addresses
    $toEmail = $global:ToEmailTextBox.Text.Trim()
    $ccEmail = $global:CcEmailTextBox.Text.Trim()
    
    # Validate To email
    if ([string]::IsNullOrEmpty($toEmail)) {
        Write-ToConsole "Error: Please enter a recipient email address." "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Please enter a recipient email address in the 'To:' field.",
            "Email Required",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    # Validate email format
    if (-not (Test-EmailFormat -Email $toEmail)) {
        Write-ToConsole "Error: Invalid email format for recipient." "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Please enter a valid email address.",
            "Invalid Email",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    # Validate CC if provided
    if (-not [string]::IsNullOrEmpty($ccEmail) -and -not (Test-EmailFormat -Email $ccEmail)) {
        Write-ToConsole "Error: Invalid email format for CC." "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Please enter a valid CC email address or leave it blank.",
            "Invalid Email",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    # Save email addresses for future use
    Save-EmailConfig -ToEmail $toEmail -CcEmail $ccEmail
    
    # Confirm before sending
    $confirmMessage = "Send investigation report email?`n`n"
    $confirmMessage += "To: $toEmail`n"
    if (-not [string]::IsNullOrEmpty($ccEmail)) {
        $confirmMessage += "CC: $ccEmail`n"
    }
    $confirmMessage += "`nUser: $($global:LastInvestigationData.UserEmail)`n"
    $confirmMessage += "Risk Level: $($global:LastInvestigationData.RiskAssessment.RiskLevel)`n`n"
    $confirmMessage += "All report files will be attached."
    
    $confirm = [System.Windows.Forms.MessageBox]::Show(
        $confirmMessage,
        "Confirm Email",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question)
    
    if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
        Write-ToConsole "Email cancelled by user." "Warning"
        return
    }
    
    # Create callback for email function
    $logCallback = {
        param($Message, $Level)
        Write-ToConsole $Message $Level
    }
    
    Write-ToConsole "`n========================================" "Info"
    Write-ToConsole "SENDING EMAIL REPORT" "Info"
    Write-ToConsole "========================================" "Info"
    Write-ToConsole "To: $toEmail" "Info"
    if (-not [string]::IsNullOrEmpty($ccEmail)) {
        Write-ToConsole "CC: $ccEmail" "Info"
    }
    
    try {
        # Send the email report
        $result = Send-InvestigationReport `
            -InvestigationData $global:LastInvestigationData `
            -ToEmail $toEmail `
            -CcEmail $ccEmail `
            -LogCallback $logCallback
        
        if ($result) {
            Write-ToConsole "[OK] Email sent successfully!" "Success"
            [System.Windows.Forms.MessageBox]::Show(
                "Investigation report emailed successfully to $toEmail!",
                "Email Sent",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information)
        }
    }
    catch {
        Write-ToConsole "ERROR sending email: $($_.Exception.Message)" "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Failed to send email:`n`n$($_.Exception.Message)`n`nPlease check your Exchange connection and try again.",
            "Email Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

## Save-EmailConfig and Load-EmailConfig are provided by Utilities.ps1

function Check-EmailPermission {
    try {
        $hasPermission = Test-MailSendPermission
        
        if (-not $hasPermission) {
            # Disable email button and show warning
            $global:EmailButton.Enabled = $false
            $global:EmailButton.BackColor = [System.Drawing.Color]::Gray
            $global:EmailButton.Text = "Email (No Permission)"
            
            Write-ToConsole "`n[WARN] Mail.Send permission not detected." "Warning"
            Write-ToConsole "Email report feature is disabled." "Warning"
            Write-ToConsole "To enable: Reconnect with Mail.Send scope included" "Info"
        }
        else {
            Write-ToConsole "[OK] Mail.Send permission detected - Email reports enabled" "Success"
        }
    }
    catch {
        # If check fails, keep button enabled (fail open)
        Write-ToConsole "[WARN] Could not check email permissions" "Warning"
    }
}

function Disconnect-Services {
    Write-ToConsole "`n========================================" "Info"
    Write-ToConsole "DISCONNECTING FROM M365 SERVICES" "Info"
    Write-ToConsole "========================================" "Info"
    
    try {
        # Disconnect from Microsoft Graph
        Write-ToConsole "Disconnecting from Microsoft Graph..." "Info"
        Disconnect-MgGraph -ErrorAction SilentlyContinue
        Write-ToConsole "[OK] Microsoft Graph disconnected" "Success"
        
        # Disconnect from Exchange Online
        Write-ToConsole "Disconnecting from Exchange Online..." "Info"
        Disconnect-ExchangeOnline -Confirm:$false -ErrorAction SilentlyContinue
        Write-ToConsole "[OK] Exchange Online disconnected" "Success"
        
        # Update status indicators
        $global:AuthGraphStatus.Text = "[Disconnected]"
        $global:AuthGraphStatus.ForeColor = [System.Drawing.Color]::Gray
        $global:AuthExchangeStatus.Text = "[Disconnected]"
        $global:AuthExchangeStatus.ForeColor = [System.Drawing.Color]::Gray
        $global:MainGraphStatus.Text = "[Disconnected]"
        $global:MainGraphStatus.ForeColor = [System.Drawing.Color]::Gray
        if ($global:MainExchangeStatus) {
            $global:MainExchangeStatus.Text = "[Disconnected]"
            $global:MainExchangeStatus.ForeColor = [System.Drawing.Color]::Gray
        }
        
        Write-ToConsole "========================================" "Info"
        Write-ToConsole "All services disconnected successfully" "Success"
        
        # Single confirmation dialog that closes the app immediately on OK
        $result = [System.Windows.Forms.MessageBox]::Show(
            "All M365 services have been disconnected successfully.`n`nClick OK to close CompRemed.",
            "Disconnected",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
        if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
            if ($global:MainForm) { $global:MainForm.Close() }
            else { [System.Windows.Forms.Application]::Exit() }
        }
    }
    catch {
        Write-ToConsole "Error during disconnect: $($_.Exception.Message)" "Error"
    }
}

# Export the main function
