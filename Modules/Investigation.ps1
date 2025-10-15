# Investigation Module for CompRemed
# Sprint 4: Investigation and analysis of compromised accounts
# Provides detailed investigation capabilities for security admins

# Helper function to compress large CSV files
function Compress-LargeFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        
        [Parameter(Mandatory = $false)]
        [int]$ThresholdMB = 1
    )
    
    try {
        if (-not (Test-Path $FilePath)) {
            return $FilePath
        }
        
        $fileInfo = Get-Item $FilePath
        $fileSizeMB = [math]::Round($fileInfo.Length / 1MB, 2)
        
        if ($fileSizeMB -ge $ThresholdMB) {
            $zipPath = $FilePath -replace '\.csv$', '.zip'
            
            # Use .NET compression
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            
            # Create a new zip file
            if (Test-Path $zipPath) {
                Remove-Item $zipPath -Force
            }
            
            $compression = [System.IO.Compression.CompressionLevel]::Optimal
            $zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
            $entryName = [System.IO.Path]::GetFileName($FilePath)
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $FilePath, $entryName, $compression) | Out-Null
            $zip.Dispose()
            
            # Remove original file
            Remove-Item $FilePath -Force
            
            $zipInfo = Get-Item $zipPath
            $zipSizeMB = [math]::Round($zipInfo.Length / 1MB, 2)
            
            Write-Verbose "Compressed $fileSizeMB MB to $zipSizeMB MB ($(100 - [math]::Round(($zipSizeMB/$fileSizeMB)*100, 0))% reduction)"
            
            return $zipPath
        }
        
        return $FilePath
    }
    catch {
        Write-Warning "Failed to compress file: $($_.Exception.Message)"
        return $FilePath
    }
}

# Get User Sign-In Activity
function Get-UserSignInActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [int]$DaysBack = 30,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-InvestigationLog "Investigating sign-in activity for: $UserEmail" -LogCallback $LogCallback
        Write-InvestigationLog "Retrieving sign-ins from last $DaysBack days..." -LogCallback $LogCallback
        
        $startDate = (Get-Date).AddDays(-$DaysBack).ToString("yyyy-MM-dd")
        
        # Get sign-in logs from Microsoft Graph
        $signIns = Get-MgAuditLogSignIn -Filter "userPrincipalName eq '$UserEmail' and createdDateTime ge $startDate" -All
        
        if ($signIns.Count -eq 0) {
            Write-InvestigationLog "No sign-in activity found in the last $DaysBack days" -LogCallback $LogCallback -Level "Warning"
            return @{
                TotalSignIns = 0
                SuccessfulSignIns = 0
                FailedSignIns = 0
                UniqueLocations = 0
                UniqueIPs = 0
                RiskySignIns = 0
                Details = @()
            }
        }
        
        Write-InvestigationLog "Found $($signIns.Count) sign-in events" -LogCallback $LogCallback
        
        # Analyze sign-ins
        $successful = ($signIns | Where-Object { $_.Status.ErrorCode -eq 0 }).Count
        $failed = $signIns.Count - $successful
        $locations = ($signIns | Select-Object -ExpandProperty Location -Unique | Where-Object { $_ }).Count
        $ips = ($signIns | Select-Object -ExpandProperty IpAddress -Unique).Count
        $risky = ($signIns | Where-Object { $_.RiskLevel -ne "none" -and $_.RiskLevel -ne $null }).Count
        
        Write-InvestigationLog "  [OK] Successful sign-ins: $successful" -LogCallback $LogCallback -Level "Success"
        Write-InvestigationLog "  [!] Failed sign-ins: $failed" -LogCallback $LogCallback -Level $(if ($failed -gt 10) { "Warning" } else { "Info" })
        Write-InvestigationLog "  [LOC] Unique locations: $locations" -LogCallback $LogCallback
        Write-InvestigationLog "  [IP] Unique IP addresses: $ips" -LogCallback $LogCallback
        
        if ($risky -gt 0) {
            Write-InvestigationLog "  [!!] RISKY SIGN-INS DETECTED: $risky" -LogCallback $LogCallback -Level "Error"
        }
        
        # Get top 5 most recent sign-ins
        $recentSignIns = $signIns | Sort-Object CreatedDateTime -Descending | Select-Object -First 5
        Write-InvestigationLog "`nRecent Sign-Ins:" -LogCallback $LogCallback
        foreach ($signIn in $recentSignIns) {
            $statusText = if ($signIn.Status.ErrorCode -eq 0) { "[OK] Success" } else { "[X] Failed" }
            $riskText = if ($signIn.RiskLevel -and $signIn.RiskLevel -ne "none") { " [RISK: $($signIn.RiskLevel)]" } else { "" }
            Write-InvestigationLog "  $($signIn.CreatedDateTime) | $statusText | $($signIn.Location.City), $($signIn.Location.CountryOrRegion) | $($signIn.IpAddress)$riskText" -LogCallback $LogCallback
        }
        
        return @{
            TotalSignIns = $signIns.Count
            SuccessfulSignIns = $successful
            FailedSignIns = $failed
            UniqueLocations = $locations
            UniqueIPs = $ips
            RiskySignIns = $risky
            Details = $signIns
        }
    }
    catch {
        Write-InvestigationLog "ERROR retrieving sign-in activity: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        return $null
    }
}

# Get User Audit Logs
function Get-UserAuditActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [int]$DaysBack = 30,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-InvestigationLog "`nInvestigating audit logs for: $UserEmail" -LogCallback $LogCallback
        Write-InvestigationLog "Retrieving audit activity from last $DaysBack days..." -LogCallback $LogCallback
        
        $startDate = (Get-Date).AddDays(-$DaysBack).ToString("yyyy-MM-dd")
        
        # Get directory audit logs
        $auditLogs = Get-MgAuditLogDirectoryAudit -Filter "initiatedBy/user/userPrincipalName eq '$UserEmail' and activityDateTime ge $startDate" -All
        
        if ($auditLogs.Count -eq 0) {
            Write-InvestigationLog "No audit activity found in the last $DaysBack days" -LogCallback $LogCallback -Level "Warning"
            return @{
                TotalActions = 0
                SuspiciousActions = @()
                Details = @()
            }
        }
        
        Write-InvestigationLog "Found $($auditLogs.Count) audit events" -LogCallback $LogCallback
        
        # Identify suspicious activities
        $suspiciousKeywords = @("delete", "remove", "consent", "role", "permission", "credential", "password", "mfa", "forwarding", "rule")
        $suspiciousActions = $auditLogs | Where-Object { 
            $activity = $_.ActivityDisplayName.ToLower()
            $suspiciousKeywords | Where-Object { $activity -like "*$_*" }
        }
        
        if ($suspiciousActions.Count -gt 0) {
            Write-InvestigationLog "  [!!] SUSPICIOUS ACTIVITIES DETECTED: $($suspiciousActions.Count)" -LogCallback $LogCallback -Level "Error"
            Write-InvestigationLog "`nSuspicious Actions:" -LogCallback $LogCallback
            foreach ($action in $suspiciousActions | Select-Object -First 10) {
                Write-InvestigationLog "  * $($action.ActivityDateTime) | $($action.ActivityDisplayName)" -LogCallback $LogCallback -Level "Warning"
            }
        }
        else {
            Write-InvestigationLog "  [OK] No suspicious activities detected" -LogCallback $LogCallback -Level "Success"
        }
        
        return @{
            TotalActions = $auditLogs.Count
            SuspiciousActions = $suspiciousActions
            Details = $auditLogs
        }
    }
    catch {
        Write-InvestigationLog "ERROR retrieving audit logs: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        return $null
    }
}

# Get User Mailbox Activity
function Get-UserMailboxActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [int]$DaysBack = 7,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-InvestigationLog "`nInvestigating mailbox activity for: $UserEmail" -LogCallback $LogCallback
        
        # Check inbox rules
        Write-InvestigationLog "Checking inbox rules..." -LogCallback $LogCallback
        $rules = Get-InboxRule -Mailbox $UserEmail -ErrorAction SilentlyContinue
        
        if ($rules.Count -gt 0) {
            Write-InvestigationLog "  [!] Found $($rules.Count) inbox rule(s)" -LogCallback $LogCallback -Level "Warning"
            foreach ($rule in $rules | Select-Object -First 5) {
                Write-InvestigationLog "    * $($rule.Name) - Priority: $($rule.Priority)" -LogCallback $LogCallback
                if ($rule.ForwardTo -or $rule.ForwardAsAttachmentTo) {
                    Write-InvestigationLog "      [!!] FORWARDING RULE DETECTED!" -LogCallback $LogCallback -Level "Error"
                }
            }
        }
        else {
            Write-InvestigationLog "  [OK] No inbox rules found" -LogCallback $LogCallback -Level "Success"
        }
        
        # Check mailbox forwarding
        Write-InvestigationLog "Checking mail forwarding..." -LogCallback $LogCallback
        $mailbox = Get-Mailbox -Identity $UserEmail -ErrorAction SilentlyContinue
        
        $forwardingEnabled = $false
        if ($mailbox.ForwardingAddress -or $mailbox.ForwardingSmtpAddress) {
            $forwardingEnabled = $true
            Write-InvestigationLog "  [!!] MAIL FORWARDING ENABLED!" -LogCallback $LogCallback -Level "Error"
            if ($mailbox.ForwardingAddress) {
                Write-InvestigationLog "    Internal: $($mailbox.ForwardingAddress)" -LogCallback $LogCallback -Level "Warning"
            }
            if ($mailbox.ForwardingSmtpAddress) {
                Write-InvestigationLog "    External: $($mailbox.ForwardingSmtpAddress)" -LogCallback $LogCallback -Level "Warning"
            }
        }
        else {
            Write-InvestigationLog "  [OK] No forwarding configured" -LogCallback $LogCallback -Level "Success"
        }
        
        # Check mailbox delegations
        Write-InvestigationLog "Checking mailbox delegations..." -LogCallback $LogCallback
        $permissions = Get-MailboxPermission -Identity $UserEmail | Where-Object { 
            $_.User -notlike "NT AUTHORITY\*" -and 
            $_.User -notlike "S-1-5-*" -and
            $_.IsInherited -eq $false
        }
        
        if ($permissions.Count -gt 0) {
            Write-InvestigationLog "  [!] Found $($permissions.Count) mailbox delegation(s)" -LogCallback $LogCallback -Level "Warning"
            foreach ($perm in $permissions) {
                Write-InvestigationLog "    * $($perm.User) - $($perm.AccessRights -join ', ')" -LogCallback $LogCallback
            }
        }
        else {
            Write-InvestigationLog "  [OK] No suspicious delegations found" -LogCallback $LogCallback -Level "Success"
        }
        
        # Message trace (recent sends)
        Write-InvestigationLog "Retrieving message trace (last $DaysBack days)..." -LogCallback $LogCallback
        $startDate = (Get-Date).AddDays(-$DaysBack)
        $endDate = Get-Date
        
        $messages = Get-MessageTrace -SenderAddress $UserEmail -StartDate $startDate -EndDate $endDate -PageSize 5000 -ErrorAction SilentlyContinue
        
        if ($messages) {
            Write-InvestigationLog "  Found $($messages.Count) sent message(s)" -LogCallback $LogCallback
            
            # Check for mass sending (potential spam)
            if ($messages.Count -gt 100) {
                Write-InvestigationLog "  [!] HIGH EMAIL VOLUME DETECTED: $($messages.Count) messages" -LogCallback $LogCallback -Level "Warning"
            }
            
            # Check for external recipients
            $externalMessages = $messages | Where-Object { $_.RecipientAddress -notlike "*@$($UserEmail.Split('@')[1])" }
            if ($externalMessages.Count -gt 0) {
                Write-InvestigationLog "  [>>] External messages: $($externalMessages.Count)" -LogCallback $LogCallback
            }
        }
        else {
            Write-InvestigationLog "  No messages found in trace" -LogCallback $LogCallback
        }
        
        return @{
            InboxRules = $rules
            ForwardingEnabled = $forwardingEnabled
            Delegations = $permissions
            MessageCount = if ($messages) { $messages.Count } else { 0 }
            ExternalMessageCount = if ($externalMessages) { $externalMessages.Count } else { 0 }
        }
    }
    catch {
        Write-InvestigationLog "ERROR investigating mailbox: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        return $null
    }
}

# Get Suspicious Indicators Summary
function Get-SuspiciousIndicators {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$SignInData,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$AuditData,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$MailboxData,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    Write-InvestigationLog "`n========================================" -LogCallback $LogCallback
    Write-InvestigationLog "COMPROMISE INDICATORS SUMMARY" -LogCallback $LogCallback
    Write-InvestigationLog "========================================" -LogCallback $LogCallback
    
    $indicators = @()
    $riskScore = 0
    
    # Analyze sign-in data
    if ($SignInData) {
        if ($SignInData.RiskySignIns -gt 0) {
            $indicators += "[!] Risky sign-ins detected: $($SignInData.RiskySignIns)"
            $riskScore += 30
        }
        
        if ($SignInData.FailedSignIns -gt 20) {
            $indicators += "[!] High number of failed sign-ins: $($SignInData.FailedSignIns)"
            $riskScore += 20
        }
        
        if ($SignInData.UniqueLocations -gt 5) {
            $indicators += "[!] Multiple geographic locations: $($SignInData.UniqueLocations)"
            $riskScore += 15
        }
    }
    
    # Analyze audit data
    if ($AuditData -and $AuditData.SuspiciousActions.Count -gt 0) {
        $indicators += "[!] Suspicious activities in audit logs: $($AuditData.SuspiciousActions.Count)"
        $riskScore += 25
    }
    
    # Analyze mailbox data
    if ($MailboxData) {
        if ($MailboxData.InboxRules.Count -gt 0) {
            $indicators += "[!] Inbox rules configured: $($MailboxData.InboxRules.Count)"
            $riskScore += 20
        }
        
        if ($MailboxData.ForwardingEnabled) {
            $indicators += "[!!] MAIL FORWARDING ENABLED - HIGH RISK!"
            $riskScore += 40
        }
        
        if ($MailboxData.Delegations.Count -gt 0) {
            $indicators += "[!] Mailbox delegations found: $($MailboxData.Delegations.Count)"
            $riskScore += 15
        }
        
        if ($MailboxData.MessageCount -gt 200) {
            $indicators += "[!] High email volume: $($MailboxData.MessageCount) messages"
            $riskScore += 10
        }
    }
    
    # Determine risk level
    $riskLevel = if ($riskScore -ge 70) { "[!!] CRITICAL" }
                 elseif ($riskScore -ge 40) { "[!] HIGH" }
                 elseif ($riskScore -ge 20) { "[!] MEDIUM" }
                 else { "[OK] LOW" }
    
    Write-InvestigationLog "`nRISK LEVEL: $riskLevel (Score: $riskScore/100)" -LogCallback $LogCallback -Level $(
        if ($riskScore -ge 70) { "Error" }
        elseif ($riskScore -ge 40) { "Warning" }
        else { "Success" }
    )
    
    if ($indicators.Count -gt 0) {
        Write-InvestigationLog "`nIndicators Found:" -LogCallback $LogCallback
        foreach ($indicator in $indicators) {
            Write-InvestigationLog "  $indicator" -LogCallback $LogCallback -Level "Warning"
        }
    }
    else {
        Write-InvestigationLog "  [OK] No significant compromise indicators detected" -LogCallback $LogCallback -Level "Success"
    }
    
    Write-InvestigationLog "========================================" -LogCallback $LogCallback
    
    return @{
        RiskScore = $riskScore
        RiskLevel = $riskLevel
        Indicators = $indicators
    }
}

# Run Full Investigation
function Start-FullInvestigation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$UserEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    Write-InvestigationLog "========================================" -LogCallback $LogCallback
    Write-InvestigationLog "FULL INVESTIGATION STARTED" -LogCallback $LogCallback
    Write-InvestigationLog "User: $UserEmail" -LogCallback $LogCallback
    Write-InvestigationLog "Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -LogCallback $LogCallback
    Write-InvestigationLog "========================================" -LogCallback $LogCallback
    
    # Run all investigations
    $signInData = Get-UserSignInActivity -UserEmail $UserEmail -DaysBack 30 -LogCallback $LogCallback
    $auditData = Get-UserAuditActivity -UserEmail $UserEmail -DaysBack 30 -LogCallback $LogCallback
    $mailboxData = Get-UserMailboxActivity -UserEmail $UserEmail -DaysBack 7 -LogCallback $LogCallback
    $indicators = Get-SuspiciousIndicators -UserEmail $UserEmail -SignInData $signInData -AuditData $auditData -MailboxData $mailboxData -LogCallback $LogCallback
    
    # Display Detailed Logs Section
    Write-InvestigationLog "`n========================================" -LogCallback $LogCallback
    Write-InvestigationLog "DETAILED LOGS" -LogCallback $LogCallback
    Write-InvestigationLog "========================================" -LogCallback $LogCallback
    
    # Sign-In Logs
    Write-InvestigationLog "`n--- SIGN-IN LOGS (Last 30 Days) ---" -LogCallback $LogCallback
    if ($signInData -and $signInData.Details -and $signInData.Details.Count -gt 0) {
        Write-InvestigationLog "Total entries: $($signInData.Details.Count)" -LogCallback $LogCallback
        foreach ($signIn in $signInData.Details | Select-Object -First 20) {
            $status = if ($signIn.Status.ErrorCode -eq 0) { "SUCCESS" } else { "FAILED" }
            $location = "$($signIn.Location.City), $($signIn.Location.State), $($signIn.Location.CountryOrRegion)"
            $riskLevel = if ($signIn.RiskLevel) { $signIn.RiskLevel } else { "none" }
            Write-InvestigationLog "  [$($signIn.CreatedDateTime)] $status - $($signIn.IpAddress) ($location) - Risk: $riskLevel" -LogCallback $LogCallback
        }
        if ($signInData.Details.Count -gt 20) {
            Write-InvestigationLog "  ... and $($signInData.Details.Count - 20) more entries" -LogCallback $LogCallback
        }
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    # Risky Sign-Ins
    Write-InvestigationLog "`n--- RISKY SIGN-INS ---" -LogCallback $LogCallback
    $riskySignIns = if ($signInData -and $signInData.Details) { 
        $signInData.Details | Where-Object { $_.RiskLevel -and $_.RiskLevel -ne "none" } 
    } else { @() }
    if ($riskySignIns.Count -gt 0) {
        Write-InvestigationLog "Total entries: $($riskySignIns.Count)" -LogCallback $LogCallback
        foreach ($signIn in $riskySignIns | Select-Object -First 10) {
            $location = "$($signIn.Location.City), $($signIn.Location.State), $($signIn.Location.CountryOrRegion)"
            Write-InvestigationLog "  [WARNING] [$($signIn.CreatedDateTime)] RISKY - $($signIn.IpAddress) ($location) - Risk: $($signIn.RiskLevel)" -LogCallback $LogCallback -Level "Warning"
        }
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    # Failed Sign-Ins
    Write-InvestigationLog "`n--- FAILED SIGN-INS ---" -LogCallback $LogCallback
    $failedSignIns = if ($signInData -and $signInData.Details) { 
        $signInData.Details | Where-Object { $_.Status.ErrorCode -ne 0 } 
    } else { @() }
    if ($failedSignIns.Count -gt 0) {
        Write-InvestigationLog "Total entries: $($failedSignIns.Count)" -LogCallback $LogCallback
        foreach ($signIn in $failedSignIns | Select-Object -First 10) {
            $location = if ($signIn.Location) { "$($signIn.Location.City), $($signIn.Location.CountryOrRegion)" } else { "Unknown" }
            Write-InvestigationLog "  [$($signIn.CreatedDateTime)] FAILED - $($signIn.IpAddress) ($location) - Error: $($signIn.Status.ErrorCode)" -LogCallback $LogCallback -Level "Warning"
        }
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    # Audit Logs
    Write-InvestigationLog "`n--- AUDIT LOGS ---" -LogCallback $LogCallback
    if ($auditData -and $auditData.Details -and $auditData.Details.Count -gt 0) {
        Write-InvestigationLog "Total entries: $($auditData.Details.Count)" -LogCallback $LogCallback
        foreach ($audit in $auditData.Details | Select-Object -First 15) {
            $initiatedBy = if ($audit.InitiatedBy.User) { $audit.InitiatedBy.User.UserPrincipalName } else { "System" }
            Write-InvestigationLog "  [$($audit.ActivityDateTime)] $($audit.ActivityDisplayName) - By $initiatedBy" -LogCallback $LogCallback
        }
        if ($auditData.Details.Count -gt 15) {
            Write-InvestigationLog "  ... and $($auditData.Details.Count - 15) more entries" -LogCallback $LogCallback
        }
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    # Inbox Rules
    Write-InvestigationLog "`n--- INBOX RULES ---" -LogCallback $LogCallback
    if ($mailboxData -and $mailboxData.InboxRules -and $mailboxData.InboxRules.Count -gt 0) {
        Write-InvestigationLog "Total entries: $($mailboxData.InboxRules.Count)" -LogCallback $LogCallback
        foreach ($rule in $mailboxData.InboxRules) {
            $status = if ($rule.Enabled) { "ENABLED" } else { "DISABLED" }
            Write-InvestigationLog "  [$status] $($rule.Name) - $($rule.Description)" -LogCallback $LogCallback
        }
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    # Forwarding Configuration
    Write-InvestigationLog "`n--- FORWARDING CONFIGURATION ---" -LogCallback $LogCallback
    if ($mailboxData -and $mailboxData.ForwardingEnabled) {
        Write-InvestigationLog "[WARNING] Forwarding is ENABLED" -LogCallback $LogCallback -Level "Warning"
        # Note: Detailed forwarding info would be in mailbox settings
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    # Delegations
    Write-InvestigationLog "`n--- DELEGATIONS ---" -LogCallback $LogCallback
    if ($mailboxData -and $mailboxData.Delegations -and $mailboxData.Delegations.Count -gt 0) {
        Write-InvestigationLog "Total entries: $($mailboxData.Delegations.Count)" -LogCallback $LogCallback
        foreach ($delegation in $mailboxData.Delegations) {
            Write-InvestigationLog "  $($delegation.User) - $($delegation.AccessRights -join ', ')" -LogCallback $LogCallback
        }
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    # Message Trace
    Write-InvestigationLog "`n--- MESSAGE TRACE (Last 7 Days) ---" -LogCallback $LogCallback
    if ($mailboxData -and $mailboxData.MessageCount -gt 0) {
        Write-InvestigationLog "Total entries: $($mailboxData.MessageCount)" -LogCallback $LogCallback
        Write-InvestigationLog "External messages: $($mailboxData.ExternalMessageCount)" -LogCallback $LogCallback
        # Detailed message trace would be too verbose for console
    } else {
        Write-InvestigationLog "No relevant entries" -LogCallback $LogCallback
    }
    
    Write-InvestigationLog "`n========================================" -LogCallback $LogCallback
    Write-InvestigationLog "[OK] Investigation complete!" -LogCallback $LogCallback -Level "Success"
    
    # Build detailed logs structure for export
    $detailedLogs = @{
        SignInLogs = if ($signInData -and $signInData.Details) { $signInData.Details } else { @() }
        RiskySignIns = $riskySignIns
        FailedSignIns = $failedSignIns
        AuditLogs = if ($auditData -and $auditData.Details) { $auditData.Details } else { @() }
        InboxRules = if ($mailboxData -and $mailboxData.InboxRules) { $mailboxData.InboxRules } else { @() }
        ForwardingEnabled = if ($mailboxData) { $mailboxData.ForwardingEnabled } else { $false }
        Delegations = if ($mailboxData -and $mailboxData.Delegations) { $mailboxData.Delegations } else { @() }
        MessageCount = if ($mailboxData) { $mailboxData.MessageCount } else { 0 }
        ExternalMessageCount = if ($mailboxData) { $mailboxData.ExternalMessageCount } else { 0 }
    }
    
    return @{
        UserEmail = $UserEmail
        Timestamp = Get-Date
        SignInActivity = $signInData
        AuditActivity = $auditData
        MailboxActivity = $mailboxData
        RiskAssessment = $indicators
        DetailedLogs = $detailedLogs
    }
}

# Export Investigation Report
function Export-InvestigationReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$InvestigationData,
        
        [Parameter(Mandatory = $false)]
        [string]$OutputPath = ".\Reports",
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        # Create reports directory if it doesn't exist
        if (-not (Test-Path $OutputPath)) {
            New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
        }
        
        $userEmail = $InvestigationData.UserEmail
        $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $baseFileName = "$OutputPath\Investigation_$($userEmail.Replace('@','_'))_$timestamp"
        
        Write-InvestigationLog "`nExporting investigation report..." -LogCallback $LogCallback
        
        # Create an array to track all exported files
        $exportedFiles = @()
        
        # Create progress dialog
        $progressForm = New-Object System.Windows.Forms.Form
        $progressForm.Text = "Exporting Investigation Report"
        $progressForm.Size = New-Object System.Drawing.Size(500, 150)
        $progressForm.StartPosition = "CenterScreen"
        $progressForm.FormBorderStyle = "FixedDialog"
        $progressForm.MaximizeBox = $false
        $progressForm.MinimizeBox = $false
        $progressForm.TopMost = $true
        
        $progressLabel = New-Object System.Windows.Forms.Label
        $progressLabel.Location = New-Object System.Drawing.Point(20, 20)
        $progressLabel.Size = New-Object System.Drawing.Size(450, 60)
        $progressLabel.Text = "Preparing export..."
        $progressLabel.Font = New-Object System.Drawing.Font("Segoe UI", 10)
        $progressForm.Controls.Add($progressLabel)
        
        $progressBar = New-Object System.Windows.Forms.ProgressBar
        $progressBar.Location = New-Object System.Drawing.Point(20, 80)
        $progressBar.Size = New-Object System.Drawing.Size(450, 23)
        $progressBar.Style = "Continuous"
        $progressBar.Minimum = 0
        $progressBar.Maximum = 100
        $progressForm.Controls.Add($progressBar)
        
        # Show progress form
        $progressForm.Show()
        [System.Windows.Forms.Application]::DoEvents()
        
        # Helper function to update progress
        $updateProgress = {
            param($step, $total, $message)
            $percent = [math]::Round(($step / $total) * 100)
            $progressBar.Value = $percent
            $progressLabel.Text = "$message`n`nStep $step of $total ($percent%)"
            [System.Windows.Forms.Application]::DoEvents()
        }
        
        $currentStep = 0
        $totalSteps = 10  # JSON + Console Log + TXT + up to 7 CSV exports
        
        # Export to JSON (summary only, no detailed logs)
        $currentStep++
        & $updateProgress $currentStep $totalSteps "Exporting JSON summary report..."
        $jsonFile = "$baseFileName.json"
        $InvestigationData | ConvertTo-Json -Depth 10 | Out-File -FilePath $jsonFile -Encoding UTF8
        Write-InvestigationLog "  [OK] JSON report: $jsonFile" -LogCallback $LogCallback -Level "Success"
        $exportedFiles += $jsonFile
        
        # Export console log if available
        if ($InvestigationData.ConsoleLog -and $InvestigationData.ConsoleLog.Count -gt 0) {
            $currentStep++
            & $updateProgress $currentStep $totalSteps "Exporting console log..."
            $consoleLogFile = "$baseFileName`_Console.log"
            
            $consoleOutput = "================================================================================`r`n"
            $consoleOutput += "INVESTIGATION CONSOLE LOG`r`n"
            $consoleOutput += "================================================================================`r`n"
            $consoleOutput += "User: $($InvestigationData.UserEmail)`r`n"
            $consoleOutput += "Investigation Date: $($InvestigationData.Timestamp)`r`n"
            $consoleOutput += "Total Log Entries: $($InvestigationData.ConsoleLog.Count)`r`n"
            $consoleOutput += "================================================================================`r`n`r`n"
            
            foreach ($logEntry in $InvestigationData.ConsoleLog) {
                $levelTag = switch ($logEntry.Level) {
                    "Success" { "[OK]  " }
                    "Error"   { "[ERR] " }
                    "Warning" { "[WARN]" }
                    default   { "[INFO]" }
                }
                $consoleOutput += "$($logEntry.Timestamp) $levelTag $($logEntry.Message)`r`n"
            }
            
            $consoleOutput += "`r`n================================================================================`r`n"
            $consoleOutput += "End of Console Log`r`n"
            $consoleOutput += "================================================================================`r`n"
            
            $consoleOutput | Out-File -FilePath $consoleLogFile -Encoding UTF8
            Write-InvestigationLog "  [OK] Console log: $consoleLogFile" -LogCallback $LogCallback -Level "Success"
            $exportedFiles += $consoleLogFile
        }
        
        # Export detailed logs as separate CSV files (limited to 30 days)
        Write-InvestigationLog "`nExporting detailed logs to CSV files..." -LogCallback $LogCallback
        $failedExports = @()
        
        # 1. Sign-In Logs CSV
        if ($InvestigationData.DetailedLogs.SignInLogs.Count -gt 0) {
            try {
                $currentStep++
                & $updateProgress $currentStep $totalSteps "Exporting Sign-In Logs CSV... ($($InvestigationData.DetailedLogs.SignInLogs.Count) entries)"
                
                $signInCsv = "$baseFileName`_SignInLogs.csv"
                $InvestigationData.DetailedLogs.SignInLogs | Select-Object `
                    CreatedDateTime, UserPrincipalName, `
                    @{N='Status';E={if ($_.Status.ErrorCode -eq 0) {'Success'} else {'Failed'}}}, `
                    @{N='ErrorCode';E={$_.Status.ErrorCode}}, `
                    IpAddress, `
                    @{N='City';E={$_.Location.City}}, `
                    @{N='State';E={$_.Location.State}}, `
                    @{N='Country';E={$_.Location.CountryOrRegion}}, `
                    RiskLevel, RiskState, `
                    AppDisplayName, DeviceDetail, `
                    @{N='Browser';E={$_.DeviceDetail.Browser}}, `
                    @{N='OS';E={$_.DeviceDetail.OperatingSystem}} |
                    Export-Csv -Path $signInCsv -NoTypeInformation -Encoding UTF8
                
                $compressedFile = Compress-LargeFile -FilePath $signInCsv -ThresholdMB 1
                Write-InvestigationLog "  [OK] Sign-In Logs: $(Split-Path $compressedFile -Leaf) ($($InvestigationData.DetailedLogs.SignInLogs.Count) entries)" -LogCallback $LogCallback -Level "Success"
                $exportedFiles += $compressedFile
            }
            catch {
                $failedExports += "Sign-In Logs: $($_.Exception.Message)"
                Write-InvestigationLog "  [FAIL] Sign-In Logs export failed: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
            }
        }
        
        # 2. Risky Sign-Ins CSV
        if ($InvestigationData.DetailedLogs.RiskySignIns.Count -gt 0) {
            try {
                $currentStep++
                & $updateProgress $currentStep $totalSteps "Exporting Risky Sign-Ins CSV... ($($InvestigationData.DetailedLogs.RiskySignIns.Count) entries)"
                
                $riskyCsv = "$baseFileName`_RiskySignIns.csv"
                $InvestigationData.DetailedLogs.RiskySignIns | Select-Object `
                CreatedDateTime, UserPrincipalName, `
                IpAddress, `
                @{N='City';E={$_.Location.City}}, `
                @{N='State';E={$_.Location.State}}, `
                @{N='Country';E={$_.Location.CountryOrRegion}}, `
                RiskLevel, RiskState, RiskDetail, `
                AppDisplayName |
                Export-Csv -Path $riskyCsv -NoTypeInformation -Encoding UTF8
            
                $compressedFile = Compress-LargeFile -FilePath $riskyCsv -ThresholdMB 1
                Write-InvestigationLog "  [OK] Risky Sign-Ins: $(Split-Path $compressedFile -Leaf) ($($InvestigationData.DetailedLogs.RiskySignIns.Count) entries)" -LogCallback $LogCallback -Level "Success"
                $exportedFiles += $compressedFile
            }
            catch {
                $failedExports += "Risky Sign-Ins: $($_.Exception.Message)"
                Write-InvestigationLog "  [FAIL] Risky Sign-Ins export failed: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
            }
        }
        
        # 3. Failed Sign-Ins CSV
        if ($InvestigationData.DetailedLogs.FailedSignIns.Count -gt 0) {
            try {
                $currentStep++
                & $updateProgress $currentStep $totalSteps "Exporting Failed Sign-Ins CSV... ($($InvestigationData.DetailedLogs.FailedSignIns.Count) entries)"
            
            $failedCsv = "$baseFileName`_FailedSignIns.csv"
            $InvestigationData.DetailedLogs.FailedSignIns | Select-Object `
                CreatedDateTime, UserPrincipalName, `
                IpAddress, `
                @{N='City';E={$_.Location.City}}, `
                @{N='Country';E={$_.Location.CountryOrRegion}}, `
                @{N='ErrorCode';E={$_.Status.ErrorCode}}, `
                @{N='FailureReason';E={$_.Status.FailureReason}}, `
                AppDisplayName |
                Export-Csv -Path $failedCsv -NoTypeInformation -Encoding UTF8
            
                $compressedFile = Compress-LargeFile -FilePath $failedCsv -ThresholdMB 1
                Write-InvestigationLog "  [OK] Failed Sign-Ins: $(Split-Path $compressedFile -Leaf) ($($InvestigationData.DetailedLogs.FailedSignIns.Count) entries)" -LogCallback $LogCallback -Level "Success"
                $exportedFiles += $compressedFile
            }
            catch {
                $failedExports += "Failed Sign-Ins: $($_.Exception.Message)"
                Write-InvestigationLog "  [FAIL] Failed Sign-Ins export failed: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
            }
        }
        
        # 4. Audit Logs CSV
        if ($InvestigationData.DetailedLogs.AuditLogs.Count -gt 0) {
            try {
                $currentStep++
                & $updateProgress $currentStep $totalSteps "Exporting Audit Logs CSV... ($($InvestigationData.DetailedLogs.AuditLogs.Count) entries)"
            
            $auditCsv = "$baseFileName`_AuditLogs.csv"
            $InvestigationData.DetailedLogs.AuditLogs | Select-Object `
                ActivityDateTime, ActivityDisplayName, `
                @{N='InitiatedBy';E={if ($_.InitiatedBy.User) {$_.InitiatedBy.User.UserPrincipalName} else {'System'}}}, `
                Result, Category, `
                @{N='TargetResources';E={($_.TargetResources | ForEach-Object {$_.DisplayName}) -join '; '}}, `
                @{N='IPAddress';E={if ($_.InitiatedBy.User) {$_.InitiatedBy.User.IPAddress} else {$null}}} |
                Export-Csv -Path $auditCsv -NoTypeInformation -Encoding UTF8
            
                $compressedFile = Compress-LargeFile -FilePath $auditCsv -ThresholdMB 1
                Write-InvestigationLog "  [OK] Audit Logs: $(Split-Path $compressedFile -Leaf) ($($InvestigationData.DetailedLogs.AuditLogs.Count) entries)" -LogCallback $LogCallback -Level "Success"
                $exportedFiles += $compressedFile
            }
            catch {
                $failedExports += "Audit Logs: $($_.Exception.Message)"
                Write-InvestigationLog "  [FAIL] Audit Logs export failed: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
            }
        }
        
        # 5. Inbox Rules CSV
        if ($InvestigationData.DetailedLogs.InboxRules.Count -gt 0) {
            try {
                $currentStep++
                & $updateProgress $currentStep $totalSteps "Exporting Inbox Rules CSV... ($($InvestigationData.DetailedLogs.InboxRules.Count) entries)"
            
            $rulesCsv = "$baseFileName`_InboxRules.csv"
            $InvestigationData.DetailedLogs.InboxRules | Select-Object `
                Name, Description, Enabled, Priority, `
                @{N='Conditions';E={$_.Conditions | ConvertTo-Json -Compress}}, `
                @{N='Actions';E={$_.Actions | ConvertTo-Json -Compress}} |
                Export-Csv -Path $rulesCsv -NoTypeInformation -Encoding UTF8
            
                $compressedFile = Compress-LargeFile -FilePath $rulesCsv -ThresholdMB 1
                Write-InvestigationLog "  [OK] Inbox Rules: $(Split-Path $compressedFile -Leaf) ($($InvestigationData.DetailedLogs.InboxRules.Count) entries)" -LogCallback $LogCallback -Level "Success"
                $exportedFiles += $compressedFile
            }
            catch {
                $failedExports += "Inbox Rules: $($_.Exception.Message)"
                Write-InvestigationLog "  [FAIL] Inbox Rules export failed: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
            }
        }
        
        # 6. Delegations CSV
        if ($InvestigationData.DetailedLogs.Delegations.Count -gt 0) {
            try {
                $currentStep++
                & $updateProgress $currentStep $totalSteps "Exporting Delegations CSV... ($($InvestigationData.DetailedLogs.Delegations.Count) entries)"
            
            $delegationsCsv = "$baseFileName`_Delegations.csv"
            $InvestigationData.DetailedLogs.Delegations | Select-Object `
                Identity, User, `
                @{N='AccessRights';E={$_.AccessRights -join '; '}}, `
                IsInherited, Deny |
                Export-Csv -Path $delegationsCsv -NoTypeInformation -Encoding UTF8
            
                $compressedFile = Compress-LargeFile -FilePath $delegationsCsv -ThresholdMB 1
                Write-InvestigationLog "  [OK] Delegations: $(Split-Path $compressedFile -Leaf) ($($InvestigationData.DetailedLogs.Delegations.Count) entries)" -LogCallback $LogCallback -Level "Success"
                $exportedFiles += $compressedFile
            }
            catch {
                $failedExports += "Delegations: $($_.Exception.Message)"
                Write-InvestigationLog "  [FAIL] Delegations export failed: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
            }
        }
        
        # 7. Message Trace CSV (get 7-day trace for performance)
        $currentStep++
        & $updateProgress $currentStep $totalSteps "Retrieving Message Trace (7 days)... This may take a moment..."
        Write-InvestigationLog "`nRetrieving message trace (7 days)..." -LogCallback $LogCallback
        try {
            $startDate = (Get-Date).AddDays(-7)
            $endDate = Get-Date
            $allMessages = Get-MessageTrace -SenderAddress $userEmail -StartDate $startDate -EndDate $endDate -PageSize 5000 -ErrorAction SilentlyContinue
            
            if ($allMessages -and $allMessages.Count -gt 0) {
                $messagesCsv = "$baseFileName`_MessageTrace.csv"
                $allMessages | Select-Object `
                    Received, SenderAddress, RecipientAddress, Subject, Status, `
                    FromIP, ToIP, Size, MessageId, MessageTraceId |
                    Export-Csv -Path $messagesCsv -NoTypeInformation -Encoding UTF8
                
                $compressedFile = Compress-LargeFile -FilePath $messagesCsv -ThresholdMB 1
                Write-InvestigationLog "  [OK] Message Trace: $(Split-Path $compressedFile -Leaf) ($($allMessages.Count) entries)" -LogCallback $LogCallback -Level "Success"
                $exportedFiles += $compressedFile
            }
            else {
                Write-InvestigationLog "  [i] No messages found in trace" -LogCallback $LogCallback
            }
        }
        catch {
            $failedExports += "Message Trace: $($_.Exception.Message)"
            Write-InvestigationLog "  [FAIL] Message Trace export failed: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        }
        
        # Export summary to text
        $currentStep++
        & $updateProgress $currentStep $totalSteps "Generating text summary report..."
        $txtFile = "$baseFileName.txt"
        
        $indicatorsList = $InvestigationData.RiskAssessment.Indicators | ForEach-Object { "  * $_" }
        $indicatorsText = if ($indicatorsList) { $indicatorsList -join "`r`n" } else { "  None" }
        
        $summary = "================================================================================`r`n"
        $summary += "COMPROMISED ACCOUNT INVESTIGATION REPORT`r`n"
        $summary += "================================================================================`r`n"
        $summary += "User: $($InvestigationData.UserEmail)`r`n"
        $summary += "Investigation Date: $($InvestigationData.Timestamp)`r`n"
        $summary += "Risk Level: $($InvestigationData.RiskAssessment.RiskLevel)`r`n"
        $summary += "Risk Score: $($InvestigationData.RiskAssessment.RiskScore)/100`r`n"
        $summary += "`r`nSIGN-IN ACTIVITY (Last 30 Days):`r`n"
        $summary += "  * Total Sign-Ins: $($InvestigationData.SignInActivity.TotalSignIns)`r`n"
        $summary += "  * Successful: $($InvestigationData.SignInActivity.SuccessfulSignIns)`r`n"
        $summary += "  * Failed: $($InvestigationData.SignInActivity.FailedSignIns)`r`n"
        $summary += "  * Risky Sign-Ins: $($InvestigationData.SignInActivity.RiskySignIns)`r`n"
        $summary += "  * Unique Locations: $($InvestigationData.SignInActivity.UniqueLocations)`r`n"
        $summary += "  * Unique IPs: $($InvestigationData.SignInActivity.UniqueIPs)`r`n"
        $summary += "`r`nAUDIT ACTIVITY (Last 30 Days):`r`n"
        $summary += "  * Total Actions: $($InvestigationData.AuditActivity.TotalActions)`r`n"
        $summary += "  * Suspicious Actions: $($InvestigationData.AuditActivity.SuspiciousActions.Count)`r`n"
        $summary += "`r`nMAILBOX ACTIVITY:`r`n"
        $summary += "  * Inbox Rules: $($InvestigationData.MailboxActivity.InboxRules.Count)`r`n"
        $summary += "  * Forwarding Enabled: $($InvestigationData.MailboxActivity.ForwardingEnabled)`r`n"
        $summary += "  * Delegations: $($InvestigationData.MailboxActivity.Delegations.Count)`r`n"
        $summary += "  * Messages Sent (7 days): $($InvestigationData.MailboxActivity.MessageCount)`r`n"
        $summary += "`r`nCOMPROMISE INDICATORS:`r`n"
        $summary += "$indicatorsText`r`n"
        
        # Add Detailed Logs Section
        $summary += "`r`n================================================================================`r`n"
        $summary += "DETAILED LOGS`r`n"
        $summary += "================================================================================`r`n"
        
        # Sign-In Logs
        $summary += "`r`n--- SIGN-IN LOGS (Last 30 Days) ---`r`n"
        if ($InvestigationData.DetailedLogs.SignInLogs.Count -gt 0) {
            $summary += "Total Entries: $($InvestigationData.DetailedLogs.SignInLogs.Count)`r`n`r`n"
            foreach ($signIn in $InvestigationData.DetailedLogs.SignInLogs | Select-Object -First 20) {
                $status = if ($signIn.Status.ErrorCode -eq 0) { "SUCCESS" } else { "FAILED" }
                $location = "$($signIn.Location.City), $($signIn.Location.State), $($signIn.Location.CountryOrRegion)"
                $summary += "[$($signIn.CreatedDateTime)] $status`r`n"
                $summary += "  IP: $($signIn.IpAddress)`r`n"
                $summary += "  Location: $location`r`n"
                $summary += "  Risk: $($signIn.RiskLevel)`r`n"
                $summary += "  App: $($signIn.AppDisplayName)`r`n`r`n"
            }
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        # Risky Sign-Ins
        $summary += "`r`n--- RISKY SIGN-INS ---`r`n"
        if ($InvestigationData.DetailedLogs.RiskySignIns.Count -gt 0) {
            $summary += "Total Entries: $($InvestigationData.DetailedLogs.RiskySignIns.Count)`r`n`r`n"
            foreach ($signIn in $InvestigationData.DetailedLogs.RiskySignIns) {
                $location = "$($signIn.Location.City), $($signIn.Location.State), $($signIn.Location.CountryOrRegion)"
                $summary += "[$($signIn.CreatedDateTime)] RISKY`r`n"
                $summary += "  IP: $($signIn.IpAddress)`r`n"
                $summary += "  Location: $location`r`n"
                $summary += "  Risk Level: $($signIn.RiskLevel)`r`n"
                $summary += "  Risk State: $($signIn.RiskState)`r`n`r`n"
            }
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        # Failed Sign-Ins
        $summary += "`r`n--- FAILED SIGN-INS ---`r`n"
        if ($InvestigationData.DetailedLogs.FailedSignIns.Count -gt 0) {
            $summary += "Total Entries: $($InvestigationData.DetailedLogs.FailedSignIns.Count)`r`n`r`n"
            foreach ($signIn in $InvestigationData.DetailedLogs.FailedSignIns | Select-Object -First 10) {
                $location = if ($signIn.Location) { "$($signIn.Location.City), $($signIn.Location.CountryOrRegion)" } else { "Unknown" }
                $summary += "[$($signIn.CreatedDateTime)] FAILED`r`n"
                $summary += "  IP: $($signIn.IpAddress)`r`n"
                $summary += "  Location: $location`r`n"
                $summary += "  Error: $($signIn.Status.ErrorCode)`r`n`r`n"
            }
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        # Audit Logs
        $summary += "`r`n--- AUDIT LOGS ---`r`n"
        if ($InvestigationData.DetailedLogs.AuditLogs.Count -gt 0) {
            $summary += "Total Entries: $($InvestigationData.DetailedLogs.AuditLogs.Count)`r`n`r`n"
            foreach ($audit in $InvestigationData.DetailedLogs.AuditLogs | Select-Object -First 15) {
                $initiatedBy = if ($audit.InitiatedBy.User) { $audit.InitiatedBy.User.UserPrincipalName } else { "System" }
                $summary += "[$($audit.ActivityDateTime)] $($audit.ActivityDisplayName)`r`n"
                $summary += "  Initiated by: $initiatedBy`r`n"
                $summary += "  Result: $($audit.Result)`r`n`r`n"
            }
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        # Inbox Rules
        $summary += "`r`n--- INBOX RULES ---`r`n"
        if ($InvestigationData.DetailedLogs.InboxRules.Count -gt 0) {
            $summary += "Total Entries: $($InvestigationData.DetailedLogs.InboxRules.Count)`r`n`r`n"
            foreach ($rule in $InvestigationData.DetailedLogs.InboxRules) {
                $status = if ($rule.Enabled) { "ENABLED" } else { "DISABLED" }
                $summary += "[$status] $($rule.Name)`r`n"
                $summary += "  Description: $($rule.Description)`r`n`r`n"
            }
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        # Forwarding Configuration
        $summary += "`r`n--- FORWARDING CONFIGURATION ---`r`n"
        if ($InvestigationData.DetailedLogs.ForwardingEnabled) {
            $summary += "Forwarding is ENABLED`r`n"
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        # Delegations
        $summary += "`r`n--- DELEGATIONS ---`r`n"
        if ($InvestigationData.DetailedLogs.Delegations.Count -gt 0) {
            $summary += "Total Entries: $($InvestigationData.DetailedLogs.Delegations.Count)`r`n`r`n"
            foreach ($delegation in $InvestigationData.DetailedLogs.Delegations) {
                $summary += "$($delegation.User) - $($delegation.AccessRights -join ', ')`r`n"
            }
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        # Message Trace
        $summary += "`r`n--- MESSAGE TRACE (Last 7 Days) ---`r`n"
        if ($InvestigationData.DetailedLogs.MessageCount -gt 0) {
            $summary += "Total Entries: $($InvestigationData.DetailedLogs.MessageCount)`r`n"
            $summary += "External Messages: $($InvestigationData.DetailedLogs.ExternalMessageCount)`r`n"
        } else {
            $summary += "No relevant entries`r`n"
        }
        
        $summary += "`r`n================================================================================`r`n"
        $summary += "Generated by CompRemed - Compromised Account Remediation Tool`r`n"
        $summary += "================================================================================`r`n"
        
        $summary | Out-File -FilePath $txtFile -Encoding UTF8
        Write-InvestigationLog "  [OK] Text summary: $txtFile" -LogCallback $LogCallback -Level "Success"
        $exportedFiles += $txtFile
        
        # Complete progress
        & $updateProgress $totalSteps $totalSteps "Export complete!"
        Start-Sleep -Milliseconds 500
        $progressForm.Close()
        $progressForm.Dispose()
        
        # Report export summary
        if ($failedExports.Count -eq 0) {
            Write-InvestigationLog "`n[OK] All reports exported successfully!" -LogCallback $LogCallback -Level "Success"
        } else {
            Write-InvestigationLog "`n[WARN] Export completed with $($failedExports.Count) failure(s):" -LogCallback $LogCallback -Level "Warning"
            foreach ($failure in $failedExports) {
                Write-InvestigationLog "  - $failure" -LogCallback $LogCallback -Level "Warning"
            }
        }
        Write-InvestigationLog "Total files exported: $($exportedFiles.Count)" -LogCallback $LogCallback -Level "Success"
        
        $consoleLogFile = $exportedFiles | Where-Object { $_ -match '_Console\.log$' } | Select-Object -First 1
        
        return @{
            JSONReport = $jsonFile
            TextReport = $txtFile
            ConsoleLog = $consoleLogFile
            CSVFiles = $exportedFiles | Where-Object { $_ -match '\.(csv|zip)$' }
            AllFiles = $exportedFiles
        }
    }
    catch {
        # Close progress form if there's an error
        if ($progressForm -and -not $progressForm.IsDisposed) {
            $progressForm.Close()
            $progressForm.Dispose()
        }
        
        Write-InvestigationLog "ERROR exporting report: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        return $null
    }
}

# Send Investigation Report via Email
function Send-InvestigationReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$InvestigationData,
        
        [Parameter(Mandatory = $true)]
        [string]$ToEmail,
        
        [Parameter(Mandatory = $false)]
        [string]$CcEmail,
        
        [Parameter(Mandatory = $false)]
        [scriptblock]$LogCallback
    )
    
    try {
        Write-InvestigationLog "Preparing email report..." -LogCallback $LogCallback
        
        # First, export the report to get file paths
        Write-InvestigationLog "Exporting reports for email attachment..." -LogCallback $LogCallback
        $reportFiles = Export-InvestigationReport -InvestigationData $InvestigationData -LogCallback $LogCallback
        
        if (-not $reportFiles) {
            throw "Failed to export report files"
        }
        
        # Extract domain from compromised user email
        $userEmail = $InvestigationData.UserEmail
        $domain = $userEmail.Split('@')[1]
        
        # Build email subject
        $subject = "Email account remediation for $domain"
        
        # Build email body (plain text with risk score prominent)
        $body = @"
EMAIL ACCOUNT REMEDIATION REPORT
================================================================================

INVESTIGATION SUMMARY
User Account: $userEmail
Investigation Date: $($InvestigationData.Timestamp)

*** RISK ASSESSMENT ***
Risk Level: $($InvestigationData.RiskAssessment.RiskLevel)
Risk Score: $($InvestigationData.RiskAssessment.RiskScore)/100

COMPROMISE INDICATORS:
"@
        
        if ($InvestigationData.RiskAssessment.Indicators.Count -gt 0) {
            foreach ($indicator in $InvestigationData.RiskAssessment.Indicators) {
                $body += "`n  * $indicator"
            }
        } else {
            $body += "`n  * No significant compromise indicators detected"
        }
        
        $body += @"


ACTIVITY SUMMARY:
Sign-In Activity (Last 30 Days):
  - Total Sign-Ins: $($InvestigationData.SignInActivity.TotalSignIns)
  - Successful: $($InvestigationData.SignInActivity.SuccessfulSignIns)
  - Failed: $($InvestigationData.SignInActivity.FailedSignIns)
  - Risky Sign-Ins: $($InvestigationData.SignInActivity.RiskySignIns)
  - Unique Locations: $($InvestigationData.SignInActivity.UniqueLocations)
  - Unique IP Addresses: $($InvestigationData.SignInActivity.UniqueIPs)

Mailbox Activity:
  - Inbox Rules: $($InvestigationData.MailboxActivity.InboxRules.Count)
  - Forwarding Enabled: $($InvestigationData.MailboxActivity.ForwardingEnabled)
  - Delegations: $($InvestigationData.MailboxActivity.Delegations.Count)
  - Messages Sent (7 days): $($InvestigationData.MailboxActivity.MessageCount)

ATTACHED FILES:
"@
        
        # List all attached files
        foreach ($file in $reportFiles.AllFiles) {
            $fileName = Split-Path $file -Leaf
            $fileSize = [math]::Round((Get-Item $file).Length / 1KB, 2)
            $body += "`n  * $fileName ($fileSize KB)"
        }
        
        $body += @"


RECOMMENDED ACTIONS:
1. Review detailed logs in attached files
2. Verify all remediation steps were completed
3. Monitor user activity for next 30 days
4. Consider additional security training for user
5. Review and update security policies if needed

================================================================================
This report was generated by CompRemed - Compromised Account Remediation Tool
For questions or concerns, please contact your IT Security team.
================================================================================
"@
        
        Write-InvestigationLog "Building email message..." -LogCallback $LogCallback
        
        # Get current user info for "From" address
        $currentUser = Get-MgContext
        if (-not $currentUser -or -not $currentUser.Account) {
            throw "Not authenticated to Microsoft Graph. Please reconnect."
        }
        
        # Build recipient list
        $recipients = @(
            @{
                EmailAddress = @{
                    Address = $ToEmail
                }
            }
        )
        
        # Build CC list if provided
        $ccRecipients = @()
        if (-not [string]::IsNullOrEmpty($CcEmail)) {
            $ccRecipients = @(
                @{
                    EmailAddress = @{
                        Address = $CcEmail
                    }
                }
            )
        }
        
        # Prepare attachments
        Write-InvestigationLog "Attaching files to email..." -LogCallback $LogCallback
        $attachments = @()
        
        foreach ($filePath in $reportFiles.AllFiles) {
            $fileName = Split-Path $filePath -Leaf
            $fileBytes = [System.IO.File]::ReadAllBytes($filePath)
            $fileBase64 = [System.Convert]::ToBase64String($fileBytes)
            
            $attachments += @{
                "@odata.type" = "#microsoft.graph.fileAttachment"
                Name = $fileName
                ContentBytes = $fileBase64
            }
            
            Write-InvestigationLog "  [+] Attached: $fileName" -LogCallback $LogCallback
        }
        
        # Build the message
        $message = @{
            Subject = $subject
            Body = @{
                ContentType = "Text"
                Content = $body
            }
            ToRecipients = $recipients
            Attachments = $attachments
        }
        
        if ($ccRecipients.Count -gt 0) {
            $message.CcRecipients = $ccRecipients
        }
        
        # Send the email using Microsoft Graph
        Write-InvestigationLog "Sending email via Microsoft Graph..." -LogCallback $LogCallback
        
        $params = @{
            Message = $message
            SaveToSentItems = $true
        }
        
        Send-MgUserMail -UserId $currentUser.Account -BodyParameter $params
        
        Write-InvestigationLog "[OK] Email sent successfully to $ToEmail" -LogCallback $LogCallback -Level "Success"
        
        return $true
    }
    catch {
        Write-InvestigationLog "ERROR sending email: $($_.Exception.Message)" -LogCallback $LogCallback -Level "Error"
        throw
    }
}

# Helper function for investigation logging
function Write-InvestigationLog {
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

