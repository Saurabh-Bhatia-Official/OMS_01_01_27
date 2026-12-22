-- V8 Migration: Operations, Facilities, Docs, Approvals, Surveys, ATS & Travel (27-38)

-- Module 27: Office Asset & IT Inventory Tracking
CREATE TABLE IF NOT EXISTS office_assets (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    asset_tag VARCHAR(50) NOT NULL UNIQUE,
    serial_number VARCHAR(100) UNIQUE,
    name VARCHAR(150) NOT NULL,
    category VARCHAR(60) NOT NULL,
    brand VARCHAR(80),
    model VARCHAR(80),
    purchase_date DATE,
    purchase_cost NUMERIC(12,2),
    warranty_expiry DATE,
    status VARCHAR(30) NOT NULL DEFAULT 'Available',
    assigned_employee_id VARCHAR(64) REFERENCES employees(id) ON DELETE SET NULL,
    notes VARCHAR(400),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS asset_assignments (
    id VARCHAR(64) PRIMARY KEY,
    asset_id VARCHAR(64) NOT NULL REFERENCES office_assets(id) ON DELETE CASCADE,
    employee_id VARCHAR(64) NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    assigned_by VARCHAR(100) NOT NULL,
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    returned_at TIMESTAMPTZ,
    condition_notes VARCHAR(300)
);

CREATE TABLE IF NOT EXISTS asset_maintenance (
    id VARCHAR(64) PRIMARY KEY,
    asset_id VARCHAR(64) NOT NULL REFERENCES office_assets(id) ON DELETE CASCADE,
    issue_summary VARCHAR(250) NOT NULL,
    vendor_name VARCHAR(120),
    service_date DATE NOT NULL,
    cost NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    status VARCHAR(30) NOT NULL DEFAULT 'Scheduled',
    notes VARCHAR(400),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 28: Internal Helpdesk & IT Ticketing
CREATE TABLE IF NOT EXISTS helpdesk_tickets (
    id VARCHAR(64) PRIMARY KEY,
    ticket_number VARCHAR(30) NOT NULL UNIQUE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    requester_user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    assigned_to_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    category VARCHAR(60) NOT NULL,
    priority VARCHAR(20) NOT NULL DEFAULT 'Medium',
    subject VARCHAR(200) NOT NULL,
    description VARCHAR(1000) NOT NULL,
    status VARCHAR(25) NOT NULL DEFAULT 'Open',
    resolution_notes VARCHAR(600),
    resolved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ticket_comments (
    id VARCHAR(64) PRIMARY KEY,
    ticket_id VARCHAR(64) NOT NULL REFERENCES helpdesk_tickets(id) ON DELETE CASCADE,
    author_username VARCHAR(100) NOT NULL,
    body VARCHAR(1000) NOT NULL,
    is_internal BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 29: Visitor & Front-Desk Management
CREATE TABLE IF NOT EXISTS visitor_logs (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    visitor_name VARCHAR(150) NOT NULL,
    company VARCHAR(150),
    email VARCHAR(150),
    phone VARCHAR(40) NOT NULL,
    purpose VARCHAR(300) NOT NULL,
    host_employee_id VARCHAR(64) REFERENCES employees(id) ON DELETE SET NULL,
    host_name VARCHAR(150),
    badge_code VARCHAR(40),
    status VARCHAR(25) NOT NULL DEFAULT 'Checked In',
    check_in_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    check_out_at TIMESTAMPTZ,
    notes VARCHAR(300)
);

-- Module 30: Desk & Conference Room Booking
CREATE TABLE IF NOT EXISTS workspace_desks (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    code VARCHAR(40) NOT NULL,
    zone_or_floor VARCHAR(80),
    resource_type VARCHAR(25) NOT NULL DEFAULT 'DESK',
    capacity INTEGER NOT NULL DEFAULT 1,
    amenities VARCHAR(250),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_desk_office_code UNIQUE (office_id, code)
);

CREATE TABLE IF NOT EXISTS desk_bookings (
    id VARCHAR(64) PRIMARY KEY,
    desk_id VARCHAR(64) NOT NULL REFERENCES workspace_desks(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    booking_date DATE NOT NULL,
    start_time VARCHAR(10) NOT NULL,
    end_time VARCHAR(10) NOT NULL,
    purpose VARCHAR(250),
    status VARCHAR(20) NOT NULL DEFAULT 'Confirmed',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 31: Office Stationery & Pantry Supplies
CREATE TABLE IF NOT EXISTS supply_items (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    sku VARCHAR(40) NOT NULL,
    name VARCHAR(150) NOT NULL,
    category VARCHAR(50) NOT NULL,
    unit VARCHAR(30) NOT NULL DEFAULT 'pcs',
    quantity_in_stock INTEGER NOT NULL DEFAULT 0,
    reorder_level INTEGER NOT NULL DEFAULT 10,
    unit_cost NUMERIC(10,2) NOT NULL DEFAULT 0.00,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_supply_office_sku UNIQUE (office_id, sku)
);

CREATE TABLE IF NOT EXISTS supply_requests (
    id VARCHAR(64) PRIMARY KEY,
    item_id VARCHAR(64) NOT NULL REFERENCES supply_items(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    requested_by_user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL,
    reason VARCHAR(300),
    status VARCHAR(25) NOT NULL DEFAULT 'Pending',
    reviewed_by VARCHAR(100),
    issued_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS supply_transactions (
    id VARCHAR(64) PRIMARY KEY,
    item_id VARCHAR(64) NOT NULL REFERENCES supply_items(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    transaction_type VARCHAR(20) NOT NULL,
    quantity INTEGER NOT NULL,
    actor_username VARCHAR(100) NOT NULL,
    notes VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 32: Facility Maintenance & Vendor Logs
CREATE TABLE IF NOT EXISTS facility_vendors (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE SET NULL,
    name VARCHAR(150) NOT NULL,
    service_category VARCHAR(80) NOT NULL,
    contact_person VARCHAR(120),
    email VARCHAR(150),
    phone VARCHAR(40) NOT NULL,
    contract_end_date DATE,
    rating NUMERIC(2,1),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS maintenance_requests (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    vendor_id VARCHAR(64) REFERENCES facility_vendors(id) ON DELETE SET NULL,
    reported_by_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    title VARCHAR(180) NOT NULL,
    category VARCHAR(60) NOT NULL,
    location_detail VARCHAR(150) NOT NULL,
    priority VARCHAR(20) NOT NULL DEFAULT 'Medium',
    description VARCHAR(600),
    estimated_cost NUMERIC(12,2) DEFAULT 0.00,
    actual_cost NUMERIC(12,2) DEFAULT 0.00,
    status VARCHAR(25) NOT NULL DEFAULT 'Open',
    scheduled_date DATE,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 33: Document Versioning & E-Signatures
CREATE TABLE IF NOT EXISTS document_versions (
    id VARCHAR(64) PRIMARY KEY,
    media_file_id VARCHAR(64) NOT NULL REFERENCES media_files(id) ON DELETE CASCADE,
    version_number INTEGER NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    secure_url TEXT NOT NULL,
    public_id VARCHAR(255),
    file_size BIGINT NOT NULL DEFAULT 0,
    change_summary VARCHAR(400),
    uploaded_by VARCHAR(100) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_doc_version_num UNIQUE (media_file_id, version_number)
);

CREATE TABLE IF NOT EXISTS signature_requests (
    id VARCHAR(64) PRIMARY KEY,
    media_file_id VARCHAR(64) NOT NULL REFERENCES media_files(id) ON DELETE CASCADE,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE SET NULL,
    requested_by VARCHAR(100) NOT NULL,
    signer_email VARCHAR(150) NOT NULL,
    signer_name VARCHAR(150) NOT NULL,
    provider VARCHAR(40) NOT NULL DEFAULT 'INTERNAL',
    external_envelope_id VARCHAR(150),
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    message VARCHAR(400),
    signed_at TIMESTAMPTZ,
    expires_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 34: Multi-Level Approval Workflows
CREATE TABLE IF NOT EXISTS approval_workflows (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    module_name VARCHAR(50) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS approval_steps (
    id VARCHAR(64) PRIMARY KEY,
    workflow_id VARCHAR(64) NOT NULL REFERENCES approval_workflows(id) ON DELETE CASCADE,
    step_order INTEGER NOT NULL,
    step_name VARCHAR(120) NOT NULL,
    approver_role VARCHAR(50),
    approver_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT uq_workflow_step_order UNIQUE (workflow_id, step_order)
);

CREATE TABLE IF NOT EXISTS approval_instances (
    id VARCHAR(64) PRIMARY KEY,
    workflow_id VARCHAR(64) NOT NULL REFERENCES approval_workflows(id) ON DELETE CASCADE,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE SET NULL,
    module_name VARCHAR(50) NOT NULL,
    reference_id VARCHAR(64) NOT NULL,
    requester_username VARCHAR(100) NOT NULL,
    current_step_order INTEGER NOT NULL DEFAULT 1,
    total_steps INTEGER NOT NULL DEFAULT 1,
    status VARCHAR(25) NOT NULL DEFAULT 'Pending',
    summary VARCHAR(300),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS approval_actions (
    id VARCHAR(64) PRIMARY KEY,
    instance_id VARCHAR(64) NOT NULL REFERENCES approval_instances(id) ON DELETE CASCADE,
    step_order INTEGER NOT NULL,
    actor_username VARCHAR(100) NOT NULL,
    decision VARCHAR(20) NOT NULL,
    comments VARCHAR(400),
    acted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 35: Employee Engagement & Pulse Surveys
CREATE TABLE IF NOT EXISTS pulse_surveys (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    title VARCHAR(180) NOT NULL,
    description VARCHAR(500),
    is_anonymous BOOLEAN NOT NULL DEFAULT TRUE,
    status VARCHAR(20) NOT NULL DEFAULT 'Active',
    closes_at DATE,
    created_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS survey_questions (
    id VARCHAR(64) PRIMARY KEY,
    survey_id VARCHAR(64) NOT NULL REFERENCES pulse_surveys(id) ON DELETE CASCADE,
    question_order INTEGER NOT NULL DEFAULT 1,
    prompt VARCHAR(400) NOT NULL,
    question_type VARCHAR(20) NOT NULL DEFAULT 'RATING',
    options_csv VARCHAR(500)
);

CREATE TABLE IF NOT EXISTS survey_responses (
    id VARCHAR(64) PRIMARY KEY,
    survey_id VARCHAR(64) NOT NULL REFERENCES pulse_surveys(id) ON DELETE CASCADE,
    question_id VARCHAR(64) NOT NULL REFERENCES survey_questions(id) ON DELETE CASCADE,
    respondent_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    rating_value INTEGER,
    answer_text VARCHAR(600),
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 36: Recruitment & Applicant Tracking (ATS)
CREATE TABLE IF NOT EXISTS job_postings (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    job_code VARCHAR(30) NOT NULL UNIQUE,
    title VARCHAR(150) NOT NULL,
    department VARCHAR(100) NOT NULL,
    employment_type VARCHAR(40) NOT NULL DEFAULT 'Full-Time',
    location VARCHAR(150),
    openings INTEGER NOT NULL DEFAULT 1,
    description VARCHAR(1500),
    status VARCHAR(25) NOT NULL DEFAULT 'Open',
    posted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    closing_date DATE
);

CREATE TABLE IF NOT EXISTS candidates (
    id VARCHAR(64) PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(40),
    current_company VARCHAR(120),
    experience_years NUMERIC(4,1) DEFAULT 0.0,
    resume_url TEXT,
    skills VARCHAR(400),
    source VARCHAR(50) DEFAULT 'Direct',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS job_applications (
    id VARCHAR(64) PRIMARY KEY,
    job_posting_id VARCHAR(64) NOT NULL REFERENCES job_postings(id) ON DELETE CASCADE,
    candidate_id VARCHAR(64) NOT NULL REFERENCES candidates(id) ON DELETE CASCADE,
    stage VARCHAR(30) NOT NULL DEFAULT 'Applied',
    rating INTEGER,
    notes VARCHAR(500),
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_job_candidate UNIQUE (job_posting_id, candidate_id)
);

CREATE TABLE IF NOT EXISTS interviews (
    id VARCHAR(64) PRIMARY KEY,
    application_id VARCHAR(64) NOT NULL REFERENCES job_applications(id) ON DELETE CASCADE,
    interviewer_username VARCHAR(100) NOT NULL,
    round_name VARCHAR(80) NOT NULL,
    scheduled_at TIMESTAMPTZ NOT NULL,
    meeting_link TEXT,
    status VARCHAR(25) NOT NULL DEFAULT 'Scheduled',
    feedback VARCHAR(600),
    score INTEGER,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 38: Travel & Fleet Desk Management
CREATE TABLE IF NOT EXISTS travel_requests (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    origin VARCHAR(120) NOT NULL,
    destination VARCHAR(120) NOT NULL,
    departure_date DATE NOT NULL,
    return_date DATE NOT NULL,
    purpose VARCHAR(400) NOT NULL,
    estimated_budget NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    travel_mode VARCHAR(30) NOT NULL DEFAULT 'Flight',
    status VARCHAR(25) NOT NULL DEFAULT 'Pending',
    reviewed_by VARCHAR(100),
    reviewer_remarks VARCHAR(300),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS fleet_vehicles (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    registration_number VARCHAR(40) NOT NULL UNIQUE,
    vehicle_type VARCHAR(40) NOT NULL,
    make_model VARCHAR(100) NOT NULL,
    capacity INTEGER NOT NULL DEFAULT 4,
    odometer_km INTEGER NOT NULL DEFAULT 0,
    status VARCHAR(25) NOT NULL DEFAULT 'Available',
    insurance_expiry DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS vehicle_assignments (
    id VARCHAR(64) PRIMARY KEY,
    vehicle_id VARCHAR(64) NOT NULL REFERENCES fleet_vehicles(id) ON DELETE CASCADE,
    travel_request_id VARCHAR(64) REFERENCES travel_requests(id) ON DELETE SET NULL,
    driver_name VARCHAR(120),
    assigned_to_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    start_odometer INTEGER,
    end_odometer INTEGER,
    status VARCHAR(25) NOT NULL DEFAULT 'Assigned',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_assets_office ON office_assets(office_id, status);
CREATE INDEX IF NOT EXISTS idx_tickets_office ON helpdesk_tickets(office_id, status);
CREATE INDEX IF NOT EXISTS idx_visitors_office ON visitor_logs(office_id, status);
CREATE INDEX IF NOT EXISTS idx_desk_bookings_date ON desk_bookings(desk_id, booking_date);
CREATE INDEX IF NOT EXISTS idx_supply_items_office ON supply_items(office_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_office ON maintenance_requests(office_id, status);
CREATE INDEX IF NOT EXISTS idx_sig_requests_file ON signature_requests(media_file_id);
CREATE INDEX IF NOT EXISTS idx_approval_instances_status ON approval_instances(status, module_name);
CREATE INDEX IF NOT EXISTS idx_survey_responses_survey ON survey_responses(survey_id);
CREATE INDEX IF NOT EXISTS idx_job_apps_posting ON job_applications(job_posting_id, stage);
CREATE INDEX IF NOT EXISTS idx_travel_requests_user ON travel_requests(user_id, status);
