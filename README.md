# CompRemed v1.0.0 – Compromised M365 Email Remediation Toolkit

CompRemed is a Windows Forms GUI tool built with PowerShell 7 that guides security admins through investigation and remediation of compromised Microsoft 365 email accounts.

## What’s in v1
- Authentication and SSO
	- Microsoft Graph OAuth in browser with required scopes (includes Mail.Send)
	- Exchange Online connection via MSAL cache (silent SSO when available), browser fallback
	- Clean disconnect: single confirmation closes the app
- GUI and UX
	- Responsive layout with status indicators for Graph/EXO
	- Admin UPN field starts empty; enter and press Enter to connect
	- Colorized console output
- Remediation steps (1–6)
	- Reset password, revoke sessions, block sign-in, remove inbox rules/forwarding, enable MFA
	- Confirmation dialogs and clear results summaries
- Investigation workflows
	- Sign-in, risky/failed sign-ins, audit logs, mailbox activity, delegations, message trace
	- JSON/TXT summaries, 8 CSV exports with auto-zip for large files
	- Console log export capturing full timeline
- Email reporting
	- Sends investigation bundle to reviewers (uses Mail.Send scope)
	- Persisted To/CC configuration in `Config/email-config.json`

## Requirements
- Windows 10/11
- PowerShell 7.0+ (recommended 7.5.x)
- Modules:
	- Microsoft.Graph 2.x (Authentication, Users, Identity.SignIns, Reports, Identity.DirectoryManagement)
	- ExchangeOnlineManagement 3.x
	- Optional: MSAL.PS 4.x (for silent SSO to EXO)

## Install modules (once per machine/user)
```powershell
Install-Module Microsoft.Graph -Scope CurrentUser -Force
Install-Module ExchangeOnlineManagement -Scope CurrentUser -Force
# Optional for silent Exchange SSO
Install-Module MSAL.PS -Scope CurrentUser -Force
```

## How to run
```powershell
# Recommended: ensures PowerShell 7 and STA mode for Windows Forms
.\Start-CompRemed-PS7.ps1

# Or, when already in PowerShell 7
.\CompRemed.ps1
```

1) Enter your Global Admin UPN in the auth window and click Connect.
2) Complete the browser login for Microsoft Graph.
3) Exchange will connect silently if a token is available, otherwise the browser opens.
4) Proceed with investigation/remediation; export and email reports as needed.

## Permissions and scopes
CompRemed requests Graph scopes including: User.ReadWrite.All, User.RevokeSessions.All, AuditLog.Read.All, Directory.Read.All, RoleManagement.Read.All, Mail.Send. Ensure your account has sufficient roles (Global Admin recommended) and consent is allowed per policy.

## Disconnect behavior
Click Disconnect to show a single confirmation dialog; choosing OK closes the app and tears down sessions cleanly.

## Notes
- Reports are written to the `Reports/` folder with timestamped filenames.
- Email settings are stored in `Config/email-config.json` for reuse.
- If Exchange SSO isn’t available from MSAL cache, you’ll be prompted to sign in via browser.

See `ProjectPlan.md` for sprint details and roadmap, and `CHANGELOG.md` for version history.