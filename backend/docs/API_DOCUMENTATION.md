# OMS Backend — REST API Documentation (All 50 Modules)

Base URL: `http://localhost:8080`
Response Envelope: `ApiResponse<T>` (`{ success, message, data, timestamp }`)
Error Envelope: `ErrorResponse` (`{ success: false, status, error, message, path, timestamp, fieldErrors? }`)
Authentication: `Authorization: Bearer <JWT>` (except `/api/health`, `/actuator/health`, `/api/auth/login`, `/api/auth/register*`, `/api/auth/verify-office-code`, `/api/auth/create-office-account`, `/api/auth/forgot-password`, `/api/offices/verify-code/{code}`).

---

## FREE VERSION (Modules 01–15)

| Module | Endpoint | Method | Auth / Role | Purpose |
|--------|----------|--------|-------------|---------|
| 01 Dashboard | `/api/office-ops/dashboard?officeId=` | GET | Authenticated | Personal attendance, leave balance, tasks, meetings, notices, office counts, unread notifications, recent activities |
| 02 Workspace Setup | `/api/workspace/settings`, `/api/workspace/holidays`, `/api/workspace/holidays/{id}` | GET, PUT, POST, DELETE | Read: Auth; Write: SUPER_ADMIN, OFFICE_ADMIN (holidays: +MANAGER) | Working calendar, weekend/grace rules, timezone validation, holiday CRUD with duplicate prevention |
| 03 Branch & Office | `/api/offices`, `/api/offices/selectable`, `/api/offices/{id}`, `/api/offices/{id}/status`, `/api/offices/{id}/logo` | GET, POST, PUT, PATCH, DELETE | Read: Auth; Write: SUPER_ADMIN | Office directory CRUD, status toggle, 12-digit code verification, Cloudinary logo |
| 04 Employee Directory | `/api/employees`, `/api/employees/departments`, `/api/employees/{id}`, `/api/employees/{id}/photo`, `/api/employees/{id}/document` | GET, POST, PUT, DELETE | Read: Auth; Write: SUPER_ADMIN, OFFICE_ADMIN, MANAGER; Delete: SUPER_ADMIN, OFFICE_ADMIN | Employee CRUD, search/filter, office transfer count sync, self-manager prevention, Cloudinary assets |
| 05 Attendance | `/api/office-ops/attendance/check-in`, `/check-out`, `/{id}/correct`, `/attendance`, `/attendance/all` | POST, PATCH, GET | Staff own; `/all` & `/correct`: ADMIN/MANAGER | Check-in/out, roster-aware punctuality, `workMinutes`, duplicate prevention, date/status filters, admin regularization |
| 06 Shift & Roster | `/api/workspace/shifts`, `/api/workspace/shifts/{id}`, `/api/workspace/roster`, `/api/workspace/roster/range`, `/api/workspace/roster/{id}` | GET, POST, PUT, DELETE | Write: ADMIN/MANAGER | Shift CRUD with HH:mm validation, roster scheduling with duplicate employee+date check |
| 07 Leaves | `/api/office-ops/leaves/types`, `/leaves/balance`, `/leaves`, `/leaves/all`, `/leaves/{id}/status`, `/leaves/{id}/cancel`, `/leaves/{id}/attachment` | GET, POST, PATCH | Own apply/cancel; Approve: ADMIN/MANAGER | Leave types, balances, overlap & balance checks, approval marks attendance `On Leave` |
| 08 Tasks | `/api/office-ops/tasks`, `/tasks/{id}`, `/tasks/{id}/status`, `/tasks/{id}/history` | GET, POST, PUT, PATCH, DELETE | Delete: ADMIN/MANAGER | Task CRUD, assignee, filters (status/priority/assignee/overdue), audit history |
| 09 Meetings & Rooms | `/api/office-ops/rooms`, `/rooms/available`, `/meetings`, `/meetings/{id}` | GET, POST, PUT, DELETE | Rooms write: ADMIN/MANAGER | Room registry, availability lookup, meeting CRUD, booking conflict prevention |
| 10 Notices | `/api/office-ops/notices`, `/notices/{id}`, `/notices/{id}/attachment` | GET, POST, PUT, DELETE | Write: ADMIN/MANAGER | Pinning, expiry filtering, Draft/Published status, visibility, Cloudinary attachment |
| 11 Documents | `/api/media`, `/upload/image`, `/upload/document`, `/{id}`, `/{id}/download`, `/{id}/replace`, `/folders`, `/entity/{type}/{id}` | GET, POST, PUT, DELETE | Update/Delete: ADMIN/MANAGER | Cloudinary-backed repository, metadata update, office/visibility fields, download link |
| 12 Profile & Account | `/api/auth/me`, `/profile`, `/preferences`, `/change-password`, `/api/users/{id}/avatar` | GET, PATCH, POST, DELETE | Authenticated (self or SUPER_ADMIN) | Profile, preferences, BCrypt password change, avatar ownership checks |
| 13 Super Admin Overview | `/api/dashboard/super-admin`, `/api/dashboard/super-admin/overview` | GET | SUPER_ADMIN, OFFICE_ADMIN | Org-wide stats, role breakdown, pending leaves, today's check-ins, real DB uptime |
| 14 Operational Reports | `/api/reports/summary`, `/employees`, `/tasks`, `/punctuality`, `/leave-utilization`, `/export`, `/export/pdf` | GET | Authenticated | DB-computed metrics, filtered CSV (`SUMMARY`, `ATTENDANCE`, `LEAVES`, `TASKS`), multi-page PDF |
| 15 Notifications & Search | `/api/notifications`, `/broadcast`, `/{id}/read`, `/read-all`, `/{id}`; `/api/search?q=` | GET, POST, PATCH, DELETE | Broadcast: ADMIN/MANAGER | Filtered feed, ownership checks, office-scoped DB global search |

## PAID VERSION (Modules 16–50)

| Module | Endpoint Prefix | Key Endpoints | Roles |
|--------|-----------------|---------------|-------|
| 16 Granular RBAC | `/api/rbac` | `/modules`, `/roles`, `/roles/{id}`, `/users/{id}/role`, `/check`, `/permissions`, `/permissions/{roleName}` | SUPER_ADMIN (read: OFFICE_ADMIN) |
| 17 Geo-Fence & Biometric | `/api/geofence`, `/api/biometric` | `/geofence`, `/verify`, `/check-in`; `/biometric/devices`, `/biometric/logs` | Admin/Manager; Check-in: Auth |
| 18 Hybrid & Remote Work | `/api/remote-work` | `/policies`, `/requests`, `/requests/{id}/status` | Self submit; ADMIN/MANAGER review |
| 19 Advanced Leave Policies | `/api/leave-policies` | `/`, `/{id}/run-accrual`, `/my-accruals` | Admin configure/run; Auth own accruals |
| 20 Projects & Sprints | `/api/projects`, `/api/sprints`, `/api/project-tasks` | Project CRUD, sprints, tasks, auto progress % | Admin/Manager create; Auth tasks |
| 21 Timesheets | `/api/timesheets` | `/`, `/{id}/status`, `/summary` | Self submit (24h/day validation); review: ADMIN/MANAGER |
| 22 Onboarding & Offboarding | `/api/onboarding`, `/api/offboarding` | `/workflows`, `/{wfId}/tasks`, `/tasks/{id}`; `/offboarding`, `/{id}/clearance` | Admin/Manager |
| 23 Performance & OKRs | `/api/performance/reviews`, `/api/okrs` | Reviews with weighted final rating; objectives & key results auto % | Reviews: ADMIN/MANAGER; OKRs: Auth |
| 24 Training & Compliance | `/api/training` | `/courses`, `/enrollments`, `/enrollments/{id}`, `/compliance-summary` | Admin/Manager |
| 25 Payroll | `/api/payroll` | `/structures`, `/runs`, `/runs/{id}/finalize`, `/payslips` | SUPER_ADMIN (read: OFFICE_ADMIN) |
| 26 Expenses | `/api/expenses` | `/`, `/{id}/status`, `/summary` | Self submit; review/reimburse: ADMIN/MANAGER |
| 27 Assets & IT Inventory | `/api/assets` | `/`, `/{id}/assign`, `/{id}/return`, `/{id}/maintenance` | Admin/Manager |
| 28 Helpdesk & Ticketing | `/api/helpdesk/tickets` | `/`, `/{id}`, `/{id}/comments` | Auth create/comment; triage: ADMIN/MANAGER |
| 29 Visitors | `/api/visitors` | `/`, `/check-in`, `/{id}/check-out` | Authenticated |
| 30 Desk & Room Booking | `/api/desks` | `/`, `/bookings`, `/bookings/{id}/cancel` | Admin create; Auth book/cancel |
| 31 Stationery & Pantry | `/api/supplies` | `/`, `/requests`, `/requests/{id}/issue`, `/{id}/restock` | Auth request; Admin/Manager issue/restock |
| 32 Facility & Vendors | `/api/facilities` | `/vendors`, `/maintenance`, `/maintenance/{id}/status` | Admin/Manager |
| 33 Versioning & E-Sign | `/api/documents/{id}/versions`, `/api/signatures` | Versions CRUD, signature requests & status | Admin/Manager versions; Auth sign req |
| 34 Multi-Level Approvals | `/api/approvals` | `/workflows`, `/instances`, `/instances/{id}/action` | Admin workflows; Manager/Admin approve |
| 35 Pulse Surveys | `/api/surveys` | `/`, `/{id}`, `/{id}/responses`, `/{id}/results` | Admin/Manager create/results; Auth respond |
| 36 Recruitment (ATS) | `/api/ats` | `/jobs`, `/candidates`, `/applications`, `/{id}/stage`, `/interviews`, `/pipeline` | Admin/Manager |
| 37 Org Chart | `/api/org-chart` | `/`, `/direct-reports/{managerEmployeeId}` | Authenticated |
| 38 Travel & Fleet | `/api/travel`, `/api/fleet` | `/travel/requests`, `/status`; `/fleet/vehicles`, `/{id}/assign` | Self travel; Admin/Manager fleet & approve |
| 39 Multi-Channel Alerts | `/api/alerts` | `/rules`, `/{id}`, `/{id}/trigger`, `/logs` | Admin/Manager |
| 40 Workforce Analytics | `/api/analytics/workforce` | `?officeId=&days=30` | Admin/Manager |
| 41 Executive KPIs | `/api/kpis` | `/`, `/dashboard`, `/{id}` | Admin/Manager |
| 42 Bulk Data Import | `/api/imports` | `/employees` (multipart CSV), `/jobs`, `/jobs/{id}` | SUPER_ADMIN, OFFICE_ADMIN |
| 43 REST API & Calendar | `/api/integrations` | `/api-keys`, `/calendars`, `/calendars/export.ics` | Keys: SUPER_ADMIN; Calendars: Auth |
| 44 Audit & Compliance | `/api/audit` | `/logs`, `/compliance-summary`, `/export` (CSV) | SUPER_ADMIN, OFFICE_ADMIN |
| 45 Security & SSO | `/api/security` | `/policy`, `/sso`, `/sessions`, `/login-attempts` | SUPER_ADMIN |
| 46 Backup & Uptime SLA | `/api/backups` | `/`, `/{id}/verify`, `/{id}/restore`, `/purge`, `/uptime/check`, `/uptime/sla` | SUPER_ADMIN |
| 47 Offline Check-In Sync | `/api/office-ops/attendance/sync` | `POST /sync`, `GET /sync/history` | Authenticated |
| 48 Capacity Forecasting | `/api/forecasting` | `/`, `/summary` | Admin/Manager |
| 49 Billing & Licensing | `/api/billing` | `/plans`, `/subscriptions`, `/subscriptions/{id}` | Plans read: Auth; Write/Subs: SUPER_ADMIN |
| 50 Multi-Company Governance | `/api/governance` | `/groups`, `/companies`, `/companies/{id}/users`, `/consolidated-report` | SUPER_ADMIN (companies read: OFFICE_ADMIN) |

## External Integration Provider Contracts (Credentials Required for Live Calls)
- `BiometricDeviceProvider` (`com.oms.app.service.integration`) — Hardware vendor API credentials
- `ESignatureProvider` — DocuSign / Adobe Sign / Zoho Sign API keys
- `AlertChannelProvider` — SMTP / Twilio / FCM credentials
- `ExternalCalendarProvider` — Google Calendar / Microsoft Graph OAuth2 credentials
- `SsoProvider` — SAML 2.0 / OIDC issuer & client credentials
- `PaymentGatewayProvider` — Stripe / Razorpay API keys
- Cloudinary (`CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`)
