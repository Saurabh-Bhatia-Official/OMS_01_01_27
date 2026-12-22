# OMS Backend — 50-Module Audit & Progress Checklist

Stack: Java 17, Spring Boot 3.5.7, Spring Data JPA, Hibernate, Spring Security, JWT (`jjwt` 0.12.6), PostgreSQL (Neon), Flyway, Cloudinary SDK 1.39.0, Maven.
Migrations preserved untouched: `V1__init_schema.sql`, `V3__complete_14_modules.sql`.
New migrations added (additive, `IF NOT EXISTS`):
- `V6__complete_partial_and_core_modules.sql`
- `V7__hr_workforce_paid_modules.sql`
- `V8__ops_facilities_docs_paid_modules.sql`
- `V9__enterprise_analytics_governance_modules.sql`

> Note: Code implementation is **complete across all 50 modules**. Live runtime verification against Neon PostgreSQL / Cloudinary / external SaaS providers and Maven execution inside the locked sandbox are tracked separately below.

| # | Module | Initial Audit | Final Code Status | Primary Files |
|---|--------|---------------|-------------------|---------------|
| 01 | Personal & Office Dashboard | PARTIAL | COMPLETED | `OfficeOpsService`, `OfficeOpsController` |
| 02 | Organization & Workspace Setup | PARTIAL | COMPLETED | `WorkspaceConfigService`, `WorkspaceConfigController` |
| 03 | Branch & Office Location Management | COMPLETED | COMPLETED (preserved) | `OfficeService`, `OfficeController` |
| 04 | Employee & Staff Directory | PARTIAL | COMPLETED | `EmployeeService`, `EmployeeController` |
| 05 | Daily Attendance & Punctuality Tracking | PARTIAL | COMPLETED | `OfficeOpsService`, `AttendanceRecord` |
| 06 | Shift & Roster Management | PARTIAL | COMPLETED | `WorkspaceConfigService`, `ShiftRosterRepository` |
| 07 | Leave Management & Balances | PARTIAL | COMPLETED | `OfficeOpsService`, `LeaveType`, `LeaveRequest` |
| 08 | Task & Deliverable Tracking | PARTIAL | COMPLETED | `OfficeOpsService`, `TaskHistory`, `OfficeTask` |
| 09 | Meetings & Room Scheduling | PARTIAL | COMPLETED | `OfficeOpsService`, `MeetingRoom`, `OfficeMeeting` |
| 10 | Notice & Announcement Board | PARTIAL | COMPLETED | `OfficeOpsService`, `OfficeNotice` |
| 11 | Basic Document Repository | PARTIAL | COMPLETED | `CloudinaryService`, `MediaController`, `MediaFile` |
| 12 | User Profile & Account Settings | PARTIAL | COMPLETED | `AuthController`, `UserService`, `UserController` |
| 13 | Super Admin Command Overview | PARTIAL | COMPLETED | `ReportService`, `ReportController` |
| 14 | Standard Operational Reports | PARTIAL | COMPLETED | `ReportService`, `ReportController` |
| 15 | In-App Notifications & Global Search | PARTIAL | COMPLETED | `NotificationService`, `SearchService` |
| 16 | Granular Roles & Permissions (RBAC) | PARTIAL | COMPLETED | `RbacService`, `RbacController`, `RbacRole` |
| 17 | Geo-Fenced & Biometric Attendance | MISSING | COMPLETED (hardware live sync: BLOCKED) | `WorkforcePolicyService`, `BiometricDeviceProvider` |
| 18 | Hybrid & Remote Work Management | MISSING | COMPLETED | `WorkforcePolicyService`, `WorkforcePolicyController` |
| 19 | Advanced Leave Policies & Accruals | MISSING | COMPLETED | `WorkforcePolicyService`, `LeavePolicy`, `LeaveAccrual` |
| 20 | Project & Sprint Workspace | MISSING | COMPLETED | `ProjectTimesheetService`, `ProjectTimesheetController` |
| 21 | Timesheets & Work-Hour Logging | MISSING | COMPLETED | `ProjectTimesheetService`, `ProjectTimesheetController` |
| 22 | Employee Onboarding & Offboarding | MISSING | COMPLETED | `HrLifecycleService`, `HrLifecycleController` |
| 23 | Performance Appraisals & OKRs | MISSING | COMPLETED | `HrLifecycleService`, `HrLifecycleController` |
| 24 | Training & Compliance Learning | MISSING | COMPLETED | `HrLifecycleService`, `HrLifecycleController` |
| 25 | Payroll Processing & Salary Structures | MISSING | COMPLETED | `PayrollExpenseService`, `PayrollExpenseController` |
| 26 | Employee Expense & Reimbursement | MISSING | COMPLETED | `PayrollExpenseService`, `PayrollExpenseController` |
| 27 | Office Asset & IT Inventory Tracking | MISSING | COMPLETED | `AssetHelpdeskVisitorService`, `AssetHelpdeskVisitorController` |
| 28 | Internal Helpdesk & IT Ticketing | MISSING | COMPLETED | `AssetHelpdeskVisitorService`, `AssetHelpdeskVisitorController` |
| 29 | Visitor & Front-Desk Management | MISSING | COMPLETED | `AssetHelpdeskVisitorService`, `AssetHelpdeskVisitorController` |
| 30 | Desk & Conference Room Booking | MISSING | COMPLETED | `DeskSupplyFacilityService`, `DeskSupplyFacilityController` |
| 31 | Office Stationery & Pantry Supplies | MISSING | COMPLETED | `DeskSupplyFacilityService`, `DeskSupplyFacilityController` |
| 32 | Facility Maintenance & Vendor Logs | MISSING | COMPLETED | `DeskSupplyFacilityService`, `DeskSupplyFacilityController` |
| 33 | Document Versioning & E-Signatures | MISSING | COMPLETED (external e-sign: BLOCKED) | `DocsApprovalsSurveysService`, `ESignatureProvider` |
| 34 | Multi-Level Approval Workflows | MISSING | COMPLETED | `DocsApprovalsSurveysService`, `DocsApprovalsSurveysController` |
| 35 | Employee Engagement & Pulse Surveys | MISSING | COMPLETED | `DocsApprovalsSurveysService`, `DocsApprovalsSurveysController` |
| 36 | Recruitment & Applicant Tracking (ATS) | MISSING | COMPLETED | `RecruitmentOrgTravelService`, `RecruitmentOrgTravelController` |
| 37 | Org Chart & Hierarchy Visualizer | MISSING | COMPLETED | `RecruitmentOrgTravelService`, `RecruitmentOrgTravelController` |
| 38 | Travel & Fleet Desk Management | MISSING | COMPLETED | `RecruitmentOrgTravelService`, `RecruitmentOrgTravelController` |
| 39 | Automated Multi-Channel Alerts | MISSING | COMPLETED (email/SMS/push: BLOCKED) | `EnterpriseAnalyticsIntegrationService`, `AlertChannelProvider` |
| 40 | Advanced Workforce Analytics | PARTIAL | COMPLETED | `EnterpriseAnalyticsIntegrationService` |
| 41 | Custom Executive KPI Dashboards | MISSING | COMPLETED | `EnterpriseAnalyticsIntegrationService` |
| 42 | Bulk Data Import & Migration | MISSING | COMPLETED | `EnterpriseAnalyticsIntegrationService` |
| 43 | REST API & Calendar Integrations | PARTIAL | COMPLETED (Google/Outlook OAuth: BLOCKED) | `EnterpriseAnalyticsIntegrationService`, `ExternalCalendarProvider` |
| 44 | Audit Trail & Compliance Centre | PARTIAL | COMPLETED | `AuditService`, `AuditComplianceController`, `AuditLog` |
| 45 | Enterprise Security & SSO Controls | PARTIAL | COMPLETED (live SAML/OIDC IdP: BLOCKED) | `SecurityGovernanceBillingService`, `SsoProvider` |
| 46 | System Backup, Recovery & Uptime SLA | PARTIAL | COMPLETED | `SystemBackupService`, `SystemBackupController`, `UptimeCheck` |
| 47 | Mobile App & Offline Check-In Sync | PARTIAL | COMPLETED | `OfficeOpsService`, `OfflineSyncLog` |
| 48 | Shift & Workforce Capacity Forecasting | MISSING | COMPLETED | `SecurityGovernanceBillingService` |
| 49 | Subscription, Licensing & Seat Billing | MISSING | COMPLETED (live payment gateway: BLOCKED) | `SecurityGovernanceBillingService`, `PaymentGatewayProvider` |
| 50 | Multi-Company & Group Governance | MISSING | COMPLETED | `SecurityGovernanceBillingService` |
