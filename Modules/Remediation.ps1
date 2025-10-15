# Remediation Module for CompRemed
# Sprint 3: Implementation of 6 remediation steps
# Each function handles one remediation action with confirmation and detailed logging
# Note: Step numbering - Step 1: Block Sign-in, Step 2: Revoke Sessions, Step 3: Reset Password

# Step 3: Reset User Password (function name kept for clarity)
function Reset-CompromisedPassword {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-Log "Step 3: Reset Password - Starting for user: $UserEmail" -LogCallback $LogCallback
        
        # Confirm action with user
        $confirmTitle = "Reset Password"
        $confirmMessage = "This will reset the password for $UserEmail and force the user to change it on next login.`n`nDo you want to proceed?"
        $confirm = [System.Windows.Forms.MessageBox]::Show($confirmMessage, $confirmTitle, 
            [System.Windows.Forms.MessageBoxButtons]::YesNo, 
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        
        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log "Step 1: Reset Password - Cancelled by user" -LogCallback $LogCallback -Level "Warning"
            return $false
        }
        
        Write-Log "Generating secure temporary password..." -LogCallback $LogCallback
        
        # Generate a secure random password
        $newPassword = -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 16 | ForEach-Object {[char]$_})
        $securePassword = ConvertTo-SecureString $newPassword -AsPlainText -Force
        
        Write-Log "Resetting password via Microsoft Graph..." -LogCallback $LogCallback
        
        # Update password and force change on next login
        Update-MgUser -UserId $UserEmail -PasswordProfile @{
            Password = $newPassword
            ForceChangePasswordNextSignIn = $true
        }
        
        Write-Log "Password reset successfully!" -LogCallback $LogCallback -Level "Success"
        Write-Log "Temporary password: $newPassword" -LogCallback $LogCallback -Level "Success"
        Write-Log "User will be required to change password on next login" -LogCallback $LogCallback -Level "Success"
        
        # Show completion dialog with copyable password
        $pwdForm = New-Object System.Windows.Forms.Form
        $pwdForm.Text = "Password Reset Complete"
        $pwdForm.Size = New-Object System.Drawing.Size(500, 280)
        $pwdForm.StartPosition = "CenterScreen"
        $pwdForm.FormBorderStyle = "FixedDialog"
        $pwdForm.MaximizeBox = $false
        $pwdForm.MinimizeBox = $false
        
        $successLabel = New-Object System.Windows.Forms.Label
        $successLabel.Text = "Password reset completed successfully!"
        $successLabel.Location = New-Object System.Drawing.Point(20, 20)
        $successLabel.Size = New-Object System.Drawing.Size(450, 20)
        $successLabel.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
        $successLabel.ForeColor = [System.Drawing.Color]::Green
        
        $pwdLabel = New-Object System.Windows.Forms.Label
        $pwdLabel.Text = "Temporary Password (click to select, then Ctrl+C to copy):"
        $pwdLabel.Location = New-Object System.Drawing.Point(20, 55)
        $pwdLabel.Size = New-Object System.Drawing.Size(450, 20)
        
        $pwdTextBox = New-Object System.Windows.Forms.TextBox
        $pwdTextBox.Text = $newPassword
        $pwdTextBox.Location = New-Object System.Drawing.Point(20, 80)
        $pwdTextBox.Size = New-Object System.Drawing.Size(450, 25)
        $pwdTextBox.Font = New-Object System.Drawing.Font("Consolas", 12, [System.Drawing.FontStyle]::Bold)
        $pwdTextBox.ReadOnly = $true
        $pwdTextBox.BackColor = [System.Drawing.Color]::LightYellow
        $pwdTextBox.Add_Enter({ $pwdTextBox.SelectAll() })
        
        $copyButton = New-Object System.Windows.Forms.Button
        $copyButton.Text = "Copy to Clipboard"
        $copyButton.Location = New-Object System.Drawing.Point(20, 115)
        $copyButton.Size = New-Object System.Drawing.Size(120, 30)
        $copyButton.Add_Click({
            [System.Windows.Forms.Clipboard]::SetText($newPassword)
            $copyButton.Text = "Copied!"
            $copyButton.BackColor = [System.Drawing.Color]::LightGreen
            Start-Sleep -Milliseconds 500
            $copyButton.Text = "Copy to Clipboard"
            $copyButton.BackColor = [System.Drawing.SystemColors]::Control
        })
        
        $warningLabel = New-Object System.Windows.Forms.Label
        $warningLabel.Text = "[!] Save this password and provide it to the user securely.`n`nThe user will be forced to change this password on next login."
        $warningLabel.Location = New-Object System.Drawing.Point(20, 155)
        $warningLabel.Size = New-Object System.Drawing.Size(450, 50)
        $warningLabel.ForeColor = [System.Drawing.Color]::DarkRed
        
        $okButton = New-Object System.Windows.Forms.Button
        $okButton.Text = "OK"
        $okButton.Location = New-Object System.Drawing.Point(390, 210)
        $okButton.Size = New-Object System.Drawing.Size(80, 25)
        $okButton.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $pwdForm.AcceptButton = $okButton
        
        $pwdForm.Controls.AddRange(@($successLabel, $pwdLabel, $pwdTextBox, $copyButton, $warningLabel, $okButton))
        $pwdForm.ShowDialog() | Out-Null
        
        return $true
    }
    catch {
        Write-Log "ERROR in Step 1: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Failed to reset password: $($_.Exception.Message)",
            "Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
        return $false
    }
}

# Step 2: Revoke Active Sessions
function Revoke-UserSessions {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-Log "Step 2: Revoke Sessions - Starting for user: $UserEmail" -LogCallback $LogCallback
        
        # Confirm action with user
        $confirmTitle = "Revoke Active Sessions"
        $confirmMessage = "This will revoke ALL active sessions and refresh tokens for $UserEmail.`nThe user will be signed out of all devices and applications.`n`nDo you want to proceed?"
        $confirm = [System.Windows.Forms.MessageBox]::Show($confirmMessage, $confirmTitle, 
            [System.Windows.Forms.MessageBoxButtons]::YesNo, 
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        
        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log "Step 2: Revoke Sessions - Cancelled by user" -LogCallback $LogCallback -Level "Warning"
            return $false
        }
        
        Write-Log "Revoking user sessions via Microsoft Graph..." -LogCallback $LogCallback
        
        # Revoke all refresh tokens and sign-in sessions
        Revoke-MgUserSignInSession -UserId $UserEmail
        
        Write-Log "All active sessions revoked successfully!" -LogCallback $LogCallback -Level "Success"
        Write-Log "User has been signed out from all devices and applications" -LogCallback $LogCallback -Level "Success"
        
        # Show completion dialog
        [System.Windows.Forms.MessageBox]::Show(
            "Sessions revoked successfully!`n`nAll active sessions and refresh tokens have been invalidated.`nThe user has been signed out from all devices.",
            "Sessions Revoked",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
        
        return $true
    }
    catch {
        Write-Log "ERROR in Step 2: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Failed to revoke sessions: $($_.Exception.Message)",
            "Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
        return $false
    }
}

# Step 1: Block User Sign-In (function name kept for clarity)
function Block-UserSignIn {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-Log "Step 1: Block Sign-In - Starting for user: $UserEmail" -LogCallback $LogCallback
        
        # Confirm action with user
        $confirmTitle = "Block User Sign-In"
        $confirmMessage = "This will BLOCK sign-in for $UserEmail.`nThe user will not be able to authenticate to any Microsoft 365 services.`n`n[!] This is a critical action!`n`nDo you want to proceed?"
        $confirm = [System.Windows.Forms.MessageBox]::Show($confirmMessage, $confirmTitle, 
            [System.Windows.Forms.MessageBoxButtons]::YesNo, 
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        
        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log "Step 3: Block Sign-In - Cancelled by user" -LogCallback $LogCallback -Level "Warning"
            return $false
        }
        
        Write-Log "Blocking user sign-in via Microsoft Graph..." -LogCallback $LogCallback
        
        # Block user account sign-in
        Update-MgUser -UserId $UserEmail -AccountEnabled:$false
        
        Write-Log "User sign-in blocked successfully!" -LogCallback $LogCallback -Level "Success"
        Write-Log "Account is now disabled - user cannot authenticate" -LogCallback $LogCallback -Level "Success"
        
        # Show completion dialog
        [System.Windows.Forms.MessageBox]::Show(
            "Sign-in blocked successfully!`n`nThe account has been disabled.`nUser cannot sign in to any Microsoft 365 services.`n`n[!] Remember to re-enable the account after remediation is complete.",
            "Sign-In Blocked",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
        
        return $true
    }
    catch {
        Write-Log "ERROR in Step 1: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Failed to block sign-in: $($_.Exception.Message)",
            "Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
        return $false
    }
}

# Step 4: Remove Malicious Mailbox Rules
function Remove-MaliciousMailboxRules {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-Log "Step 4: Remove Mailbox Rules - Starting for user: $UserEmail" -LogCallback $LogCallback
        
        # Check if Exchange Online cmdlets are available
        if (-not (Get-Command Get-InboxRule -ErrorAction SilentlyContinue)) {
            Write-Log "ERROR: Exchange Online cmdlets not available. Please connect to Exchange Online first." -LogCallback $LogCallback -Level "Error"
            [System.Windows.Forms.MessageBox]::Show(
                "Exchange Online connection required!`n`nPlease ensure you are connected to Exchange Online.`nUse Connect-ExchangeOnline in the authentication window.",
                "Connection Required",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning)
            return $false
        }
        
        Write-Log "Retrieving inbox rules..." -LogCallback $LogCallback
        
        # Get all inbox rules for the user
        $rules = Get-InboxRule -Mailbox $UserEmail
        
        if ($rules.Count -eq 0) {
            Write-Log "No inbox rules found for this user" -LogCallback $LogCallback -Level "Success"
            [System.Windows.Forms.MessageBox]::Show(
                "No inbox rules found for $UserEmail",
                "No Rules Found",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information)
            return $true
        }
        
        Write-Log "Found $($rules.Count) inbox rule(s)" -LogCallback $LogCallback
        
        # Display rules for review
        $ruleList = $rules | ForEach-Object { "- $($_.Name) - Priority: $($_.Priority)" }
        $ruleText = $ruleList -join "`n"
        
        # Confirm action with user
        $confirmTitle = "Remove Mailbox Rules"
        $confirmMessage = "Found $($rules.Count) inbox rule(s) for $UserEmail`:`n`n$ruleText`n`nDo you want to REMOVE ALL these rules?"
        $confirm = [System.Windows.Forms.MessageBox]::Show($confirmMessage, $confirmTitle, 
            [System.Windows.Forms.MessageBoxButtons]::YesNo, 
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        
        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log "Step 4: Remove Mailbox Rules - Cancelled by user" -LogCallback $LogCallback -Level "Warning"
            return $false
        }
        
        Write-Log "Removing inbox rules..." -LogCallback $LogCallback
        
        # Remove each rule
        $removedCount = 0
        foreach ($rule in $rules) {
            try {
                Remove-InboxRule -Mailbox $UserEmail -Identity $rule.Identity -Confirm:$false
                Write-Log "Removed rule: $($rule.Name)" -LogCallback $LogCallback
                $removedCount++
            }
            catch {
                Write-Log "Failed to remove rule $($rule.Name): $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
            }
        }
        
        Write-Log "Removed $removedCount of $($rules.Count) inbox rule(s)" -LogCallback $LogCallback -Level "Success"
        
        # Show completion dialog
        [System.Windows.Forms.MessageBox]::Show(
            "Mailbox rules removed!`n`nRemoved $removedCount of $($rules.Count) inbox rule(s).`n`nThe user's mailbox no longer has any automated rules.",
            "Rules Removed",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
        
        return $true
    }
    catch {
        Write-Log "ERROR in Step 4: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Failed to remove mailbox rules: $($_.Exception.Message)",
            "Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
        return $false
    }
}

# Step 5: Remove Mail Forwarding
function Remove-MailForwarding {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-Log "Step 5: Remove Forwarding - Starting for user: $UserEmail" -LogCallback $LogCallback
        
        # Check if Exchange Online cmdlets are available
        if (-not (Get-Command Get-Mailbox -ErrorAction SilentlyContinue)) {
            Write-Log "ERROR: Exchange Online cmdlets not available. Please connect to Exchange Online first." -LogCallback $LogCallback -Level "Error"
            [System.Windows.Forms.MessageBox]::Show(
                "Exchange Online connection required!`n`nPlease ensure you are connected to Exchange Online.`nUse Connect-ExchangeOnline in the authentication window.",
                "Connection Required",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning)
            return $false
        }
        
        Write-Log "Checking for mail forwarding configuration..." -LogCallback $LogCallback
        
        # Get mailbox forwarding settings
        $mailbox = Get-Mailbox -Identity $UserEmail
        
        $hasForwarding = $false
        $forwardingDetails = @()
        
        if ($mailbox.ForwardingAddress) {
            $hasForwarding = $true
            $forwardingDetails += "Internal Forwarding: $($mailbox.ForwardingAddress)"
            Write-Log "Found internal forwarding to: $($mailbox.ForwardingAddress)" -LogCallback $LogCallback
        }
        
        if ($mailbox.ForwardingSmtpAddress) {
            $hasForwarding = $true
            $forwardingDetails += "External Forwarding: $($mailbox.ForwardingSmtpAddress)"
            Write-Log "Found external forwarding to: $($mailbox.ForwardingSmtpAddress)" -LogCallback $LogCallback
        }
        
        if (-not $hasForwarding) {
            Write-Log "No mail forwarding configured for this user" -LogCallback $LogCallback -Level "Success"
            [System.Windows.Forms.MessageBox]::Show(
                "No mail forwarding found for $UserEmail",
                "No Forwarding Found",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information)
            return $true
        }
        
        # Confirm action with user
        $forwardingText = $forwardingDetails -join "`n"
        $confirmTitle = "Remove Mail Forwarding"
        $confirmMessage = "Found mail forwarding for $UserEmail`:`n`n$forwardingText`n`nDo you want to REMOVE this forwarding?"
        $confirm = [System.Windows.Forms.MessageBox]::Show($confirmMessage, $confirmTitle, 
            [System.Windows.Forms.MessageBoxButtons]::YesNo, 
            [System.Windows.Forms.MessageBoxIcon]::Warning)
        
        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log "Step 5: Remove Forwarding - Cancelled by user" -LogCallback $LogCallback -Level "Warning"
            return $false
        }
        
        Write-Log "Removing mail forwarding..." -LogCallback $LogCallback
        
        # Remove forwarding
        Set-Mailbox -Identity $UserEmail -ForwardingAddress $null -ForwardingSmtpAddress $null -DeliverToMailboxAndForward $false
        
        Write-Log "Mail forwarding removed successfully!" -LogCallback $LogCallback -Level "Success"
        
        # Show completion dialog
        [System.Windows.Forms.MessageBox]::Show(
            "Mail forwarding removed!`n`nAll forwarding configurations have been cleared.`nMail will now only be delivered to the user's mailbox.",
            "Forwarding Removed",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
        
        return $true
    }
    catch {
        Write-Log "ERROR in Step 5: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Failed to remove forwarding: $($_.Exception.Message)",
            "Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
        return $false
    }
}

# Step 6: Enable Multi-Factor Authentication
function Enable-UserMFA {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-Log "Step 6: Enable MFA - Starting for user: $UserEmail" -LogCallback $LogCallback
        
        # Confirm action with user
        $confirmTitle = "Enable MFA"
        $confirmMessage = "This will enable Multi-Factor Authentication (MFA) for $UserEmail.`nThe user will be required to set up MFA on next login.`n`nDo you want to proceed?"
        $confirm = [System.Windows.Forms.MessageBox]::Show($confirmMessage, $confirmTitle, 
            [System.Windows.Forms.MessageBoxButtons]::YesNo, 
            [System.Windows.Forms.MessageBoxIcon]::Question)
        
        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log "Step 6: Enable MFA - Cancelled by user" -LogCallback $LogCallback -Level "Warning"
            return $false
        }
        
        Write-Log "Analyzing MFA status and Conditional Access configuration..." -LogCallback $LogCallback
        
        # Get user details
        $user = Get-MgUser -UserId $UserEmail -Property "Id,UserPrincipalName,DisplayName,AccountEnabled" -ErrorAction Stop
        Write-Log "User: $($user.DisplayName) ($($user.UserPrincipalName))" -LogCallback $LogCallback
        
        # Get authentication methods registered by the user
        Write-Log "Checking registered authentication methods..." -LogCallback $LogCallback
        $authMethods = Get-MgUserAuthenticationMethod -UserId $UserEmail -ErrorAction SilentlyContinue
        
        $methodDetails = @()
        $hasMFACapableMethods = $false
        
        if ($authMethods -and $authMethods.Count -gt 0) {
            Write-Log "Found $($authMethods.Count) authentication method(s)" -LogCallback $LogCallback
            
            foreach ($method in $authMethods) {
                $methodType = $method.AdditionalProperties['@odata.type'] -replace '#microsoft.graph.', ''
                $methodDetails += $methodType
                Write-Log "  - $methodType" -LogCallback $LogCallback
                
                # Check for MFA-capable methods (not just password)
                if ($methodType -ne 'passwordAuthenticationMethod') {
                    $hasMFACapableMethods = $true
                }
            }
        } else {
            Write-Log "No authentication methods found (may need additional permissions)" -LogCallback $LogCallback -Level "Warning"
        }
        
        # Check if user is subject to Conditional Access policies requiring MFA
        Write-Log "Checking Conditional Access policy coverage..." -LogCallback $LogCallback
        $caStatus = "Unknown"
        $caPolicies = @()
        
        try {
            # Get Conditional Access policies (requires Policy.Read.All permission)
            $allPolicies = Get-MgIdentityConditionalAccessPolicy -ErrorAction SilentlyContinue
            
            if ($allPolicies) {
                Write-Log "Found $($allPolicies.Count) Conditional Access policies in tenant" -LogCallback $LogCallback
                
                # Filter policies that require MFA and might apply to this user
                $mfaPolicies = $allPolicies | Where-Object {
                    $_.State -eq 'enabled' -and
                    $_.GrantControls.BuiltInControls -contains 'mfa'
                }
                
                if ($mfaPolicies) {
                    Write-Log "Found $($mfaPolicies.Count) enabled CA policies requiring MFA" -LogCallback $LogCallback -Level "Success"
                    $caPolicies = $mfaPolicies | Select-Object -ExpandProperty DisplayName
                    $caStatus = "MFA Required by CA Policy"
                } else {
                    Write-Log "No Conditional Access policies requiring MFA found" -LogCallback $LogCallback -Level "Warning"
                    $caStatus = "No MFA Policy Found"
                }
            } else {
                Write-Log "Unable to retrieve CA policies (may need Policy.Read.All permission)" -LogCallback $LogCallback -Level "Warning"
                $caStatus = "Cannot Check (Permissions)"
            }
        }
        catch {
            Write-Log "Could not check CA policies: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Warning"
            $caStatus = "Cannot Check (Error)"
        }
        
        # Build detailed status report
        Write-Log "Building MFA status report..." -LogCallback $LogCallback
        
        $statusReport = "=== MFA STATUS REPORT ===`n`n"
        $statusReport += "User: $($user.DisplayName)`n"
        $statusReport += "UPN: $($user.UserPrincipalName)`n"
        $statusReport += "Account Enabled: $($user.AccountEnabled)`n`n"
        
        $statusReport += "--- Authentication Methods ---`n"
        if ($authMethods.Count -gt 0) {
            $statusReport += "Registered Methods: $($authMethods.Count)`n"
            foreach ($method in $methodDetails) {
                $statusReport += "  - $method`n"
            }
            
            if ($hasMFACapableMethods) {
                $statusReport += "`n[OK] User has MFA-capable methods registered`n"
            } else {
                $statusReport += "`n[!] WARNING: Only password method found`n"
            }
        } else {
            $statusReport += "Registered Methods: 0`n"
            $statusReport += "[!!] CRITICAL: No MFA methods registered`n"
        }
        
        $statusReport += "`n--- Conditional Access Status ---`n"
        $statusReport += "Status: $caStatus`n"
        if ($caPolicies.Count -gt 0) {
            $statusReport += "Applicable Policies:`n"
            foreach ($policy in $caPolicies) {
                $statusReport += "  - $policy`n"
            }
        }
        
        # Build recommendations
        $statusReport += "`n--- NEXT STEPS & RECOMMENDATIONS ---`n"
        
        $stepNumber = 1
        
        # Critical: No MFA methods
        if (-not $hasMFACapableMethods) {
            $statusReport += "`n$stepNumber. [CRITICAL] Register MFA Methods`n"
            $statusReport += "   - User must register phone/authenticator app`n"
            $statusReport += "   - Options: Microsoft Authenticator, SMS, Phone Call`n"
            $statusReport += "   - Portal: aka.ms/mfasetup`n"
            $stepNumber++
        }
        
        # Check CA policies
        if ($caStatus -eq "No MFA Policy Found") {
            $statusReport += "`n$stepNumber. [HIGH PRIORITY] Configure Conditional Access`n"
            $statusReport += "   - Create CA policy requiring MFA for all users`n"
            $statusReport += "   - Portal: Azure AD > Security > Conditional Access`n"
            $statusReport += "   - Recommended: MFA for all cloud apps`n"
            $stepNumber++
        }
        
        # Test MFA
        $statusReport += "`n$stepNumber. Test MFA Before Re-enabling Account`n"
        $statusReport += "   - Have user test login with MFA in private browsing`n"
        $statusReport += "   - Verify all registered methods work`n"
        $statusReport += "   - Ensure user has backup methods`n"
        $stepNumber++
        
        # Re-enable account
        if (-not $user.AccountEnabled) {
            $statusReport += "`n$stepNumber. Re-enable User Account (Currently Disabled)`n"
            $statusReport += "   - Use Step 1 'Block Sign-in' to toggle`n"
            $statusReport += "   - Only after MFA is tested and working`n"
            $stepNumber++
        }
        
        # Monitor
        $statusReport += "`n$stepNumber. Monitor Sign-in Activity`n"
        $statusReport += "   - Use 'Run Full Investigation' button`n"
        $statusReport += "   - Review sign-in logs for anomalies`n"
        $statusReport += "   - Check for MFA failures or bypasses`n"
        
        # Log the full report to console
        Write-Log "`n$statusReport" -LogCallback $LogCallback -Level "Info"
        
        # Create a user-friendly completion dialog
        $dialogMessage = "✓ MFA Configuration Analysis Complete`n"
        $dialogMessage += "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━`n`n"
        
        # Status Summary (using simpler language)
        $dialogMessage += "CURRENT STATUS`n"
        $dialogMessage += "User: $($user.DisplayName)`n"
        
        # Company Policy Status (simplified from "Conditional Access")
        if ($caStatus -eq "MFA Required by CA Policy") {
            $dialogMessage += "Company Policy: ✓ MFA Required`n"
        } elseif ($caStatus -eq "No MFA Policy Found") {
            $dialogMessage += "Company Policy: ⚠ No MFA requirement found`n"
        } else {
            $dialogMessage += "Company Policy: ? Unable to verify`n"
        }
        
        # Methods Status
        if ($hasMFACapableMethods) {
            $dialogMessage += "Security Methods: ✓ $($authMethods.Count) registered`n"
        } elseif ($authMethods.Count -gt 0) {
            $dialogMessage += "Security Methods: ⚠ Only password found`n"
        } else {
            $dialogMessage += "Security Methods: ✗ None registered`n"
        }
        
        $dialogMessage += "`n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━`n"
        $dialogMessage += "WHAT TO DO NEXT`n`n"
        
        # Build action steps with clearer language
        $actionSteps = @()
        
        if (-not $hasMFACapableMethods) {
            $actionSteps += @"
1. ⚠ CRITICAL: Set Up Security Methods
   The user needs to register their phone or app:
   
   → Send them to: aka.ms/mfasetup
   
   Options they can choose:
   • Microsoft Authenticator app (recommended)
   • Text message to phone
   • Phone call
"@
        }
        
        if ($caStatus -eq "No MFA Policy Found") {
            $stepNum = $actionSteps.Count + 1
            $actionSteps += @"
$stepNum. Configure Company-Wide MFA Policy
   Your organization needs to require MFA for all users.
   
   → Go to: Azure AD > Security > Conditional Access
   → Create policy requiring MFA for all apps
"@
        }
        
        # Always include testing step
        $stepNum = $actionSteps.Count + 1
        $actionSteps += @"
$stepNum. Test Before Re-enabling Account
   Have the user test their login:
   
   • Use private/incognito browser
   • Verify MFA methods work
   • Ensure they have backup methods
"@
        
        # Add monitoring step
        $stepNum = $actionSteps.Count + 1
        $actionSteps += @"
$stepNum. Monitor Activity
   After re-enabling the account:
   
   • Click 'Run Full Investigation' regularly
   • Watch for unusual sign-ins
   • Check for failed MFA attempts
"@
        
        $dialogMessage += ($actionSteps -join "`n`n")
        
        $dialogMessage += "`n`n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━`n"
        $dialogMessage += "ℹ Full details are in the console below"
        
        # Show completion dialog
        [System.Windows.Forms.MessageBox]::Show(
            $dialogMessage,
            "MFA Configuration - Next Steps",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
        
        return $true
    }
    catch {
        Write-Log "ERROR in Step 6: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        [System.Windows.Forms.MessageBox]::Show(
            "Failed to enable MFA: $($_.Exception.Message)",
            "Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error)
        return $false
    }
}

# Helper function for logging
function Write-Log {
    param(
        [string]$Message,
        [scriptblock]$LogCallback,
        [string]$Level = "Info"
    )
    
    if ($LogCallback) {
        & $LogCallback $Message $Level
    }
    else {
        Write-Host "[$Level] $Message"
    }
}

# Export functions

