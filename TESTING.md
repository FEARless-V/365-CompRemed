# CompRemed - Testing with Real M365 Credentials

## Prerequisites for Live Testing

Before testing CompRemed with actual Microsoft 365 credentials, ensure you have:

1. **Global Administrator Account**
   - A Microsoft 365 Global Administrator account
   - Username (UPN format): `admin@yourtenant.onmicrosoft.com`

2. **Required PowerShell Modules**
   ```powershell
   # Install if not already present
   Install-Module Microsoft.Graph -Scope CurrentUser
   Install-Module ExchangeOnlineManagement -Scope CurrentUser
   ```

3. **Required Permissions**
   - Global Administrator role (for full functionality)
   - Or specific delegated permissions:
     - `User.ReadWrite.All` - For password reset and account management
     - `UserAuthenticationMethod.ReadWrite.All` - For MFA management
     - `MailboxSettings.ReadWrite` - For mailbox rules and forwarding

4. **Test User Account**
   - A non-production test user account to safely test remediation steps
   - Example: `testuser@yourtenant.onmicrosoft.com`

## Testing Steps

### 1. Launch the Application
```powershell
cd "C:\Users\Fearless\Documents\Visual studio GitHub\365 CompRemed"
.\CompRemed.ps1
```

### 2. Authentication Window
- Enter your Global Admin UPN
- Click "Connect"
- Sign in through the browser-based authentication prompt
- Approve the required permissions if prompted

### 3. Main Remediation Interface
- Enter a test user email address
- Click "Validate User" to confirm the user exists
- The console will show the validation results

### 4. Test Each Remediation Step

#### Step 1: Reset Password
- Click "Step 1: Reset Password"
- Read the confirmation dialog
- Click "Yes" to proceed
- **Result:** New temporary password displayed, user must change on next login
- **Console:** Shows password reset confirmation and new password

#### Step 2: Revoke Sessions
- Click "Step 2: Revoke Sessions"
- Read the confirmation dialog
- Click "Yes" to proceed
- **Result:** All active sessions and refresh tokens revoked
- **Console:** Shows session revocation confirmation

#### Step 3: Block Sign-In
- Click "Step 3: Block Sign-in"
- Read the warning (critical action!)
- Click "Yes" to proceed
- **Result:** User account disabled
- **Console:** Shows account blocked confirmation
- **⚠️ Important:** Re-enable the account later for continued testing

#### Step 4: Remove Mailbox Rules
- Click "Step 4: Clear Mailbox Rules"
- Review the list of inbox rules (if any exist)
- Click "Yes" to remove them
- **Result:** All inbox rules removed
- **Console:** Shows each rule removed with details

#### Step 5: Remove Forwarding
- Click "Step 5: Remove Forwarding"
- Review forwarding configuration (if any exists)
- Click "Yes" to remove it
- **Result:** All mail forwarding disabled
- **Console:** Shows forwarding removal confirmation

#### Step 6: Enable MFA
- Click "Step 6: Enable MFA"
- Read the confirmation dialog
- Click "Yes" to proceed
- **Result:** MFA requirement enabled
- **Console:** Shows MFA enablement confirmation

### 5. Console Output Verification
Watch the PowerShell console at the bottom of the window:
- **Green text:** Normal info messages
- **Lime Green text:** Success messages
- **Yellow text:** Warning messages
- **Red text:** Error messages
- All messages are timestamped

### 6. Disconnect
- Click "Disconnect & Close" when testing is complete
- This will disconnect from Microsoft 365 services

## Safety Recommendations

⚠️ **DO NOT test on production accounts!**

1. **Use a test tenant** if possible
2. **Create a dedicated test user** for remediation testing
3. **Document the test user password** before resetting it
4. **Re-enable accounts** after testing Step 3 (Block Sign-In)
5. **Review changes** in the Microsoft 365 Admin Center after testing

## Expected Behavior

### Successful Execution
- Each step shows a confirmation dialog before executing
- Console shows detailed, color-coded progress
- Success dialog appears after completion
- All changes are logged to the console with timestamps

### Error Scenarios
- **Authentication errors:** Reconnect using the authentication window
- **Permission errors:** Ensure your account has Global Admin or sufficient permissions
- **User not found:** Verify the email address is correct
- **Connection errors:** Check internet connectivity and firewall settings

## Troubleshooting

### Module Import Errors
If you see "Export-ModuleMember" errors when using dot-sourcing:
```powershell
# These are warnings and can be ignored - functions still work
```

### Authentication Failures
```powershell
# Reconnect manually if needed
Connect-MgGraph -Scopes "User.ReadWrite.All","UserAuthenticationMethod.ReadWrite.All"
Connect-ExchangeOnline
```

### Permissions Denied
- Verify your account has Global Administrator role
- Check that required API permissions are granted
- Admin consent may be required for some permissions

## Post-Testing Cleanup

After testing, remember to:
1. ✅ Re-enable any blocked test accounts (Step 3)
2. ✅ Reset test user password to a known value
3. ✅ Review and document any changes made
4. ✅ Disconnect from Microsoft 365 services

## Notes

- Some steps require Exchange Online connectivity (Steps 4 & 5)
- MFA enablement (Step 6) may vary based on your tenant configuration
- All actions are logged with timestamps for audit purposes
- Confirmation dialogs prevent accidental execution
