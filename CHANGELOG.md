# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2025-10-14
### Added
- Full V1 feature set: Authentication, GUI, remediation steps, and investigation workflows.
- Microsoft Graph OAuth with required scopes; Exchange Online SSO via MSAL cache with browser fallback.
- Responsive Windows Forms UI with status indicators and colorized console.
- Report exports: JSON, TXT, 8 CSV files; auto-zip for large outputs; console log export.
- Email reporting with persisted configuration.

### Changed
- Simplified Disconnect: single dialog confirms and closes the app immediately.
- Centralized Graph scopes and MSAL client IDs; extracted Utilities module for shared helpers.
- Cleaned up diagnostics for a quiet V1 (no noisy debug output).

### Fixed
- Mail.Send permission scope added to enable emailing reports.
- UI layout and anchoring issues resolved; improved spacing and resize behavior.
- Resolved MSAL/EXO assembly conflicts by isolating token acquisition in a background job.

---

[1.0.0]: https://example.com/compremed/releases/1.0.0
