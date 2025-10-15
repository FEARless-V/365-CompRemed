# CompRemed Project Plan

## Project Overview
**CompRemed** is a Windows 10 PowerShell GUI application that automates the 6-step remediation process for compromised Microsoft 365 email accounts. It provides security administrators with a user-friendly interface to respond to compromised accounts, featuring global admin authentication, individual step execution, live PowerShell console output, and automated investigation workflows.

**Key Features:**
- Global admin authentication for MS365/Exchange/Graph access with role detection
- User email input with validation for target account remediation
- Individual execution of 6 remediation steps with confirmations
- Live PowerShell console showing all commands and results with color-coding
- Comprehensive investigation workflows with risk scoring
- **Advanced Reporting:**
  - JSON, TXT summary reports
  - 8 separate CSV exports (Sign-Ins, Audit Logs, Mailbox Activity, Message Trace)
  - Console log export with full investigation timeline
  - Automatic compression for large files (>1MB)
  - Progress indicators during export
- **Email Integration:**
  - Send reports to supervisors/reviewers
  - Professional template with risk assessment
  - All files automatically attached
- Connection status indicators (Graph/Exchange)
- PowerShell 7 Core for enhanced module support
- Planned: Compiled as standalone .exe for easy deployment

## SDLC Model: Agile
**Why Agile?**
- Iterative development allows for user feedback and requirement refinement
- Flexible to accommodate security tool requirements and compliance needs
- Enables rapid prototyping and testing of remediation workflows
- Supports collaboration between developer and security administrators
- Reduces risk through incremental delivery and validation

**Agile Principles Applied:**
- Customer collaboration over contract negotiation
- Working software over comprehensive documentation
- Responding to change over following a plan
- Individuals and interactions over processes and tools

## Project Timeline
**Estimated Duration:** 4-6 weeks
**Sprint Length:** 1 week
**Total Sprints:** 4-6

## Sprint Breakdown

### Sprint 1: Foundation & Authentication (Week 1)
**Goal:** Establish project foundation and secure authentication
**User Stories:**
- As a security admin, I want to authenticate with global admin credentials
- As a security admin, I want a basic GUI window to load
**Tasks:**
- Set up project structure (modules, folders)
- Implement authentication module (MS Graph, Exchange Online)
- Create basic GUI form with authentication fields
- Add connection status indicators
**Acceptance Criteria:**
- Successful authentication to MS365 services
- GUI loads without errors
- Connection status updates correctly
**Status: Completed** - Project structure created, authentication module implemented, basic GUI with connection status working.

### Sprint 2: Core GUI & User Input (Week 2)
**Goal:** Build the main interface and user input handling
**User Stories:**
- As a security admin, I want to input a compromised user email
- As a security admin, I want to see a PowerShell console in the GUI
**Tasks:**
- Design main GUI layout (authentication, user input, buttons, console)
- Implement user email input field with validation
- Add PowerShell console RichTextBox to bottom of window
- Create button layout for remediation steps
**Acceptance Criteria:**
- GUI displays all required elements
- User input is validated (email format)
- Console shows output correctly
**Status: Completed** - Main remediation interface with user input, 6 step buttons, and PowerShell console working correctly.

### Sprint 3: Remediation Steps Implementation (Week 3)
**Goal:** Implement the 6 individual remediation steps
**User Stories:**
- As a security admin, I want to run each remediation step individually
- As a security admin, I want confirmation dialogs before each action
- As a security admin, I want to see live command execution in console
- As a security admin, I want to see a detailed confirmation of any changes that were made
**Tasks:**
- Implement Step 1: Reset-CompromisedPassword
- Implement Step 2: Revoke-UserSessions
- Implement Step 3: Block-UserSignIn
- Implement Step 4: Remove-MaliciousMailboxRules
- Implement Step 5: Remove-MailForwarding
- Implement Step 6: Enable-UserMFA
- Add confirmation dialogs for each step
- Integrate console output for all commands
- Add color-coded logging (Info, Success, Warning, Error)
**Acceptance Criteria:**
- All 6 steps execute successfully (with proper permissions)
- Confirmation dialogs appear with clear instructions
- Console shows real-time PowerShell command output
- Detailed confirmation of changes made is displayed after each step
**Status: Completed** - All 6 remediation functions implemented with confirmation dialogs, detailed logging, success notifications, and color-coded console output.

### Sprint 4: Investigation Workflows & Testing (Week 4)
**Goal:** Add investigation features and comprehensive testing
**User Stories:**
- As a security admin, I want to investigate user sign-in activity
- As a security admin, I want to review audit logs for suspicious actions
- As a security admin, I want to export investigation reports
- As a security admin, I want to see compromised indicators highlighted
**Tasks:**
- Create Investigation module with functions:
  - Get-UserSignInActivity (last 30 days)
  - Get-UserAuditLogs (administrative actions)
  - Get-UserMailboxActivity (message trace, delegations)
  - Get-SuspiciousIndicators (risk analysis)
- Add Investigation tab to GUI
- Implement report export (JSON, CSV, HTML)
- Add "Run Full Investigation" button
- Display investigation results in console and summary view
**Acceptance Criteria:**
- Investigation runs and retrieves all data
- Summary highlights suspicious indicators
- Reports can be exported to files
- All investigation features work with proper permissions
**Status: Completed** - Full investigation module with sign-in analysis, audit log review, mailbox activity checks, risk scoring, and comprehensive report export implemented and integrated into GUI.

**Sprint 4+ Enhancements (Post-Core Development):**
- **CSV Export with Compression:**
  - All 8 log types exported as separate CSV files
  - Sign-In Logs, Risky Sign-Ins, Failed Sign-Ins (30 days)
  - Audit Logs (30 days)
  - Inbox Rules, Delegations
  - Message Trace (7 days for performance)
  - Automatic .zip compression for files >1MB
  - Individual error recovery - if one export fails, others continue

- **Progress Indicators:**
  - Real-time progress dialog during CSV export
  - Shows current file being exported with step count
  - Progress bar with percentage completion

- **Console Log Export:**
  - Full console output saved to separate .log file
  - Timestamped entries with level tags (OK, ERR, WARN, INFO)
  - Complete chronological record of investigation process

- **Email Report Feature:**
  - Send investigation reports to supervisors/reviewers
  - Plain text email with risk score prominently displayed
  - Subject: "Email account remediation for [Domain]"
  - Attaches all report files (JSON, TXT, Console.log, CSVs/ZIPs)
  - Template message with summary and recommended actions
  - Email configuration saved to Config folder for reuse
  - Automatic Mail.Send permission checking

- **UI/UX Improvements:**
  - Improved MFA completion message (human-readable, actionable)
  - Better error handling with descriptive messages
  - Permission checks with helpful guidance
  - Configuration persistence

### Sprint 5: Documentation & Deployment (Week 5) - If Needed
**Goal:** Final documentation and deployment preparation
**Tasks:**
- Complete README.md with usage instructions
- Create user manual
- Package for deployment
- Final testing and bug fixes

## Risk Management
**High Risk Items:**
- MS365 API permissions and authentication failures
- PowerShell module compatibility issues
- GUI performance with large datasets
- Security implications of remediation actions

**Mitigation Strategies:**
- Early testing of authentication flows
- Version compatibility checks before development
- Incremental testing of GUI components
- User confirmation for all destructive actions

## Quality Assurance
**Testing Strategy:**
- Unit tests for each module function
- Integration tests for MS365 API calls
- User acceptance testing for GUI workflows
- Security testing for authentication and data handling

**Code Quality:**
- Follow SOLID principles and DRY
- PowerShell best practices
- Comprehensive error handling
- Code reviews and documentation

## Success Criteria
- All 6 remediation steps work individually and with confirmations
- GUI provides clear user experience with live console output
- Investigation workflows generate useful reports
- Application compiles to standalone .exe
- Code is maintainable and follows development principles
- Documentation is complete and user-friendly

## Team Roles
- **Product Owner:** Security Administrator (user requirements)
- **Developer:** PowerShell specialist
- **Tester:** QA validation of features

## Communication Plan
- Daily stand-ups (if team >1)
- Sprint reviews with user feedback
- Documentation updates after each sprint
- Issue tracking and resolution

## Tools & Technologies
- **Language:** PowerShell 7.5.3 Core (**Migrated from PS 5.1** - Required for complex module support)
- **GUI Framework:** Windows Forms (.NET Framework)
- **APIs:** Microsoft Graph, Exchange Online
- **Compilation:** PS2EXE (planned for Sprint 5)
- **Version Control:** Git
- **Documentation:** Markdown

## Dependencies
- **PowerShell 7.5.3 Core** (Required - no function capacity limits)
- Microsoft.Graph PowerShell module (2.31.0)
  - Submodules: Authentication, Users, Identity.SignIns, Reports
- ExchangeOnlineManagement module (3.9.0)
- PS2EXE module for compilation
- Windows 10+ with .NET Framework 4.0+

This plan will be updated as the project progresses through each sprint, incorporating feedback and adjusting priorities as needed.