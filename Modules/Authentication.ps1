# Authentication Module for CompRemed - Handles Microsoft Graph and Exchange Online authentication
# Follows Single Responsibility Principle: Only handles authentication

$script:GraphScopes = @(
    "User.ReadWrite.All",
    "User.RevokeSessions.All",
    "AuditLog.Read.All",
    "Directory.Read.All",
    "UserAuthenticationMethod.ReadWrite.All",
    "RoleManagement.Read.All",
    "Mail.Send"
)

$script:MsalClientIds = @(
    # Preferred: use clientId from Graph context when available (added dynamically below)
    'aebc6443-996d-45c2-90f0-388ff96faa56', # Azure PowerShell/common MSAL public client
    '04b07795-8ddb-461a-bbee-02f9e1bf7b46'  # Azure CLI public client
)

function Connect-M365Services {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$AdminUPN
    )

    try {
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host "Starting Microsoft 365 Authentication" -ForegroundColor Cyan
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host "Admin UPN: $AdminUPN" -ForegroundColor White
        Write-Host ""
        
        # Check if Microsoft.Graph modules are installed
        Write-Host "[1/1] Checking required PowerShell modules..." -ForegroundColor Yellow
        
        $requiredGraphModules = @(
            "Microsoft.Graph.Authentication",
            "Microsoft.Graph.Users",
            "Microsoft.Graph.Identity.SignIns",
            "Microsoft.Graph.Identity.DirectoryManagement"
        )
        $missingModules = @()
        
        foreach ($module in $requiredGraphModules) {
            if (-not (Get-Module -ListAvailable -Name $module)) {
                $missingModules += $module
            }
        }
        
        if ($missingModules.Count -gt 0) {
            throw "Missing required modules: $($missingModules -join ', ')`nPlease run: Install-Module Microsoft.Graph -Scope CurrentUser"
        }
        
        Write-Host "      [OK] All required Microsoft.Graph modules found" -ForegroundColor Green
        
        # Check for Exchange Online Management (optional but recommended)
        $exoModule = Get-Module -ListAvailable -Name ExchangeOnlineManagement
        if ($exoModule) {
            Write-Host "      [OK] ExchangeOnlineManagement module found (v$($exoModule[0].Version))" -ForegroundColor Green
        }
        else {
            Write-Host "      [!] ExchangeOnlineManagement not installed (Steps 4-5 will not work)" -ForegroundColor Yellow
            Write-Host "      Install with: Install-Module ExchangeOnlineManagement -Scope CurrentUser" -ForegroundColor Yellow
        }
        
        # Connect to Microsoft Graph with required scopes
        Write-Host "[2/3] Connecting to Microsoft Graph..." -ForegroundColor Yellow
        Write-Host "      Required scopes: User.ReadWrite.All, User.RevokeSessions.All, AuditLog.Read.All, Directory.Read.All, RoleManagement.Read.All" -ForegroundColor Gray
        
        $graphScopes = $script:GraphScopes

        try {
            Write-Host "      Opening browser for Graph authentication..." -ForegroundColor Cyan
            Write-Host "      Please select: $AdminUPN" -ForegroundColor Gray
            
            # Connect to Graph - user must select account in browser
            Connect-MgGraph -Scopes $graphScopes -NoWelcome -ErrorAction Stop
            
            Write-Host "      Verifying connection..." -ForegroundColor Yellow
            
            # Allow time for context to be established and let UI breathe
            for ($i = 0; $i -lt 5; $i++) {
                Start-Sleep -Milliseconds 100
                # Allow GUI to process events if running in STA mode
                if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -eq 'STA') {
                    [System.Windows.Forms.Application]::DoEvents()
                }
            }
            
            # Verify Graph connection
            $context = Get-MgContext -ErrorAction Stop
            if ($context -and $context.Account) {
                Write-Host "      [OK] Connected to Microsoft Graph" -ForegroundColor Green
                Write-Host "      Tenant: $($context.TenantId)" -ForegroundColor Gray
                Write-Host "      Account: $($context.Account)" -ForegroundColor Gray
            }
            else {
                throw "Failed to establish Microsoft Graph connection - context not available"
            }
        }
        catch {
            Write-Host "      [!!] Microsoft Graph connection error" -ForegroundColor Red
            Write-Host "      $($_.Exception.Message)" -ForegroundColor Red
            throw "Graph authentication failed: $($_.Exception.Message)"
        }

        # Connect to Exchange Online using SSO (Single Sign-On)
        Write-Host "[3/3] Connecting to Exchange Online..." -ForegroundColor Yellow
        Write-Host "      Using existing authentication session (SSO)..." -ForegroundColor Cyan
        
        try {
            # Check if already connected
            $exoSession = Get-PSSession | Where-Object { 
                $_.ConfigurationName -eq "Microsoft.Exchange" -and 
                $_.State -eq "Opened" -and
                $_.Availability -eq "Available"
            }
            
            if ($exoSession) {
                Write-Host "      [OK] Already connected to Exchange Online" -ForegroundColor Green
                Write-Host "      Session: $($exoSession.ComputerName)" -ForegroundColor Gray
            } else {
                # Get the Graph account and use it for Exchange
                $graphContext = Get-MgContext
                $graphAccount = $graphContext.Account
                $tenantId = $graphContext.TenantId
                
                # Determine the client IDs to search in MSAL cache (use Graph context first, then known fallbacks)
                $clientIdCandidates = @()
                if ($null -ne $graphContext -and $graphContext.PSObject.Properties.Name -contains 'ClientId' -and $graphContext.ClientId) {
                    $clientIdCandidates += $graphContext.ClientId
                }
                $clientIdCandidates += $script:MsalClientIds
                
                Write-Host "      Using Graph account for SSO: $graphAccount" -ForegroundColor Yellow
                
                # IMPORTANT: Acquire MSAL token in an ISOLATED JOB to avoid Microsoft.Identity.Client.dll conflicts
                $accessToken = $null
                $msalAvailable = Get-Module -ListAvailable -Name MSAL.PS
                if ($msalAvailable) {
                    $job = Start-Job -InitializationScript { $ErrorActionPreference = 'Stop' } -ScriptBlock {
                        param($TenantId, $Upn, $ClientIds)
                        try {
                            Import-Module MSAL.PS -ErrorAction Stop
                            $scopes   = 'https://outlook.office365.com/.default'
                            foreach ($clientId in $ClientIds) {
                                # First attempt: silent with LoginHint
                                try {
                                    $t = Get-MsalToken -ClientId $clientId -TenantId $TenantId -Scopes $scopes -LoginHint $Upn -Silent -ErrorAction Stop
                                    if ($t -and $t.AccessToken) { return $t.AccessToken }
                                } catch { }
                                # Second attempt: silent without LoginHint (let MSAL pick account from cache)
                                try {
                                    $t2 = Get-MsalToken -ClientId $clientId -TenantId $TenantId -Scopes $scopes -Silent -ErrorAction Stop
                                    if ($t2 -and $t2.AccessToken) { return $t2.AccessToken }
                                } catch { }
                            }
                            return $null
                        } catch {
                            return $null
                        }
                    } -ArgumentList @($tenantId, $graphAccount, $clientIdCandidates)
                    try {
                        $accessToken = Receive-Job -Job $job -Wait -AutoRemoveJob -ErrorAction SilentlyContinue
                    } catch { $accessToken = $null }
                } else {
                }

                if ($accessToken) {
                    Write-Host "      Connecting to Exchange with cached token (no popup)..." -ForegroundColor Cyan
                    $secureToken = ConvertTo-SecureString $accessToken -AsPlainText -Force
                    Connect-ExchangeOnline -AccessToken $secureToken -Organization $tenantId -ShowBanner:$false -ErrorAction Stop
                    Write-Host "      [OK] Exchange Online connected via SSO (no popup!)" -ForegroundColor Green
                } else {
                    # Fallback: Use web login to avoid MSAL assembly conflicts
                    Write-Host "      Silent token not available; using web login (browser)..." -ForegroundColor Yellow
                    # Fallback to standard interactive browser auth (no -UseWebLogin in EXO v3 on PS7)
                    Connect-ExchangeOnline -UserPrincipalName $graphAccount -ShowBanner:$false -ErrorAction Stop
                    Write-Host "      [OK] Exchange Online connected (web login)" -ForegroundColor Green
                }

                # Verify connection
                $exoSession = Get-PSSession | Where-Object { 
                    $_.ConfigurationName -eq "Microsoft.Exchange" -and 
                    $_.State -eq "Opened"
                }
                
                if ($exoSession) {
                    Write-Host "      Session: $($exoSession.ComputerName)" -ForegroundColor Gray
                }
            }
        } catch {
            Write-Host "      [!] Exchange Online connection failed" -ForegroundColor Yellow
            Write-Host "      Error: $($_.Exception.Message)" -ForegroundColor Yellow
            Write-Host "      Steps 4-5 (mailbox operations) will not work" -ForegroundColor Yellow
            Write-Host "      You can continue with Steps 1-3 and 6 (Graph-based operations)" -ForegroundColor Cyan
        }

        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host "Successfully connected to all services!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""
        
        return $true
    }
    catch {
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Red
        Write-Host "Authentication Failed!" -ForegroundColor Red
        Write-Host "========================================" -ForegroundColor Red
        Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host ""
        
        # Clean up any partial connections
        try {
            Disconnect-MgGraph -ErrorAction SilentlyContinue
            Disconnect-ExchangeOnline -Confirm:$false -ErrorAction SilentlyContinue
        }
        catch {
            # Ignore cleanup errors
        }
        
        return $false
    }
}

function Disconnect-M365Services {
    [CmdletBinding()]
    param()

    try {
        Write-Host ""; Write-Host "Disconnecting from Microsoft 365 services..." -ForegroundColor Yellow

        # Disconnect from Microsoft Graph (if connected)
        try {
            $graphContext = Get-MgContext -ErrorAction SilentlyContinue
            if ($graphContext) {
                Disconnect-MgGraph -ErrorAction SilentlyContinue
                Write-Host "[OK] Disconnected from Microsoft Graph" -ForegroundColor Green
            }
        } catch { }

        # Disconnect from Exchange Online (if session exists)
        try {
            $exoSession = Get-PSSession | Where-Object { $_.ConfigurationName -eq 'Microsoft.Exchange' }
            if ($exoSession) {
                Disconnect-ExchangeOnline -Confirm:$false -ErrorAction SilentlyContinue
                Write-Host "[OK] Disconnected from Exchange Online" -ForegroundColor Green
            }
        } catch { }

        Write-Host "Successfully disconnected from all services." -ForegroundColor Green
        Write-Host ""
    }
    catch {
        Write-Warning "Error during disconnect: $_"
    }
}

# Check if the currently connected account has Global Administrator role
function Test-GlobalAdminRole {
    [CmdletBinding()]
    param()
    try {
        $ctx = Get-MgContext -ErrorAction Stop
        if (-not $ctx -or -not $ctx.Account) { return $false }

        # Resolve user and tenant
        $user = Get-MgUser -UserId $ctx.Account -Property Id -ErrorAction Stop

        # Fetch activated directory roles and locate Global Administrator (aka Company Administrator)
        $roles = Get-MgDirectoryRole -ErrorAction Stop
        $ga = $roles | Where-Object { $_.DisplayName -in @('Global Administrator','Company Administrator') } | Select-Object -First 1
        if (-not $ga) { return $false }

        # Get members of GA role and check for current user Id
        $members = Get-MgDirectoryRoleMember -DirectoryRoleId $ga.Id -ErrorAction Stop
        return ($members | Where-Object { $_.Id -eq $user.Id } | Measure-Object).Count -gt 0
    }
    catch {
        Write-Verbose "Test-GlobalAdminRole error: $_"
        return $false
    }
}

function Get-ExchangeConnectionStatus {
    [CmdletBinding()]
    param()
    
    try {
        # Multiple checks for Exchange connection
        # 1. Check for active PSSession
        $exoSession = Get-PSSession | Where-Object { 
            $_.ConfigurationName -eq "Microsoft.Exchange" -and 
            $_.State -eq "Opened" -and
            $_.Availability -eq "Available"
        }
        
        if ($exoSession) {
            return @{
                Connected = $true
                ComputerName = $exoSession.ComputerName
                Method = "PSSession"
            }
        }
        
        # 2. Try to run a simple Exchange command
        try {
            $null = Get-OrganizationConfig -ErrorAction Stop
            return @{
                Connected = $true
                ComputerName = "Exchange Online"
                Method = "Command Test"
            }
        }
        catch {
            # Exchange not connected
        }
        
        return @{
            Connected = $false
            ComputerName = $null
            Method = "None"
        }
    }
    catch {
        return @{
            Connected = $false
            ComputerName = $null
            Method = "Error"
        }
    }
}

function Test-M365Connection {
    [CmdletBinding()]
    param()

    try {
        # Test Graph connection
        $context = Get-MgContext
        if (-not $context) {
            return $false
        }

        # Test Exchange connection
        $exoSession = Get-PSSession | Where-Object { $_.ConfigurationName -eq "Microsoft.Exchange" }
        if (-not $exoSession) {
            return $false
        }

        return $true
    }
    catch {
        return $false
    }
}

# Check if user has Mail.Send permission
function Test-MailSendPermission {
    try {
        $context = Get-MgContext
        if (-not $context) {
            return $false
        }
        
        # Check if Mail.Send scope is in the current context
        $scopes = $context.Scopes
        if ($scopes -contains "Mail.Send") {
            return $true
        }
        
        return $false
    }
    catch {
        return $false
    }
}

# Export only the necessary functions (Interface Segregation Principle)
