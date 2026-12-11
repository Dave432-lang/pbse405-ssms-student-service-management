-- SSMS logical schema (PostgreSQL 15 or later)
-- Exercise 3: Student Service Management System, Pentecost University

CREATE TABLE roles (
    role_id    SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_name  VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE departments (
    department_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          VARCHAR(100) NOT NULL UNIQUE,
    code          VARCHAR(10)  NOT NULL UNIQUE,
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE
);

CREATE TABLE users (
    user_id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username       VARCHAR(50)  NOT NULL UNIQUE,
    email          VARCHAR(254) NOT NULL UNIQUE,
    password_hash  VARCHAR(255) NOT NULL,
    full_name      VARCHAR(120) NOT NULL,
    role_id        SMALLINT     NOT NULL REFERENCES roles (role_id) ON DELETE RESTRICT,
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    is_activated   BOOLEAN      NOT NULL DEFAULT FALSE,
    failed_logins  SMALLINT     NOT NULL DEFAULT 0 CHECK (failed_logins >= 0),
    locked_until   TIMESTAMPTZ,
    last_login_at  TIMESTAMPTZ,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE students (
    user_id         BIGINT PRIMARY KEY REFERENCES users (user_id) ON DELETE RESTRICT,
    student_number  VARCHAR(20)  NOT NULL UNIQUE,
    programme       VARCHAR(100) NOT NULL,
    level           SMALLINT     NOT NULL CHECK (level BETWEEN 100 AND 700)
);

CREATE TABLE staff_profiles (
    user_id        BIGINT PRIMARY KEY REFERENCES users (user_id) ON DELETE RESTRICT,
    staff_number   VARCHAR(20) NOT NULL UNIQUE,
    department_id  INTEGER     NOT NULL REFERENCES departments (department_id) ON DELETE RESTRICT
);
CREATE INDEX idx_staff_dept ON staff_profiles (department_id);

CREATE TABLE service_categories (
    category_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_id  INTEGER      NOT NULL REFERENCES departments (department_id) ON DELETE RESTRICT,
    name           VARCHAR(100) NOT NULL,
    description    VARCHAR(500),
    target_days    SMALLINT     NOT NULL DEFAULT 5 CHECK (target_days > 0),
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    UNIQUE (department_id, name)
);

CREATE TABLE request_statuses (
    status_id    SMALLINT PRIMARY KEY,
    status_name  VARCHAR(30) NOT NULL UNIQUE,
    is_final     BOOLEAN     NOT NULL DEFAULT FALSE,
    sort_order   SMALLINT    NOT NULL UNIQUE
);

CREATE TABLE service_requests (
    request_id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reference_no       VARCHAR(20) NOT NULL UNIQUE CHECK (reference_no ~ '^SSMS-[0-9]{4}-[0-9]{4,}$'),
    student_id         BIGINT   NOT NULL REFERENCES students (user_id) ON DELETE RESTRICT,
    category_id        INTEGER  NOT NULL REFERENCES service_categories (category_id) ON DELETE RESTRICT,
    current_status_id  SMALLINT NOT NULL REFERENCES request_statuses (status_id) ON DELETE RESTRICT,
    subject            VARCHAR(150) NOT NULL CHECK (char_length(subject) >= 3),
    description        TEXT NOT NULL CHECK (char_length(description) BETWEEN 10 AND 4000),
    resolution_note    TEXT,
    submitted_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at        TIMESTAMPTZ,
    closed_at          TIMESTAMPTZ,
    CHECK (resolved_at IS NULL OR resolved_at >= submitted_at),
    CHECK (closed_at IS NULL OR (resolved_at IS NOT NULL AND closed_at >= resolved_at)),
    CHECK (resolved_at IS NULL OR (resolution_note IS NOT NULL AND char_length(resolution_note) >= 10))
);
CREATE INDEX idx_requests_student ON service_requests (student_id, submitted_at DESC);
CREATE INDEX idx_requests_category_status ON service_requests (category_id, current_status_id);

CREATE TABLE request_assignments (
    assignment_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id     BIGINT NOT NULL REFERENCES service_requests (request_id) ON DELETE RESTRICT,
    assigned_to    BIGINT NOT NULL REFERENCES users (user_id) ON DELETE RESTRICT,
    assigned_by    BIGINT NOT NULL REFERENCES users (user_id) ON DELETE RESTRICT,
    assigned_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    unassigned_at  TIMESTAMPTZ,
    reason         VARCHAR(300),
    CHECK (unassigned_at IS NULL OR unassigned_at >= assigned_at)
);
CREATE UNIQUE INDEX uq_assignment_current ON request_assignments (request_id) WHERE unassigned_at IS NULL;
CREATE INDEX idx_assign_officer ON request_assignments (assigned_to) WHERE unassigned_at IS NULL;

CREATE TABLE status_history (
    history_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id      BIGINT   NOT NULL REFERENCES service_requests (request_id) ON DELETE RESTRICT,
    from_status_id  SMALLINT REFERENCES request_statuses (status_id) ON DELETE RESTRICT,
    to_status_id    SMALLINT NOT NULL REFERENCES request_statuses (status_id) ON DELETE RESTRICT,
    changed_by      BIGINT   NOT NULL REFERENCES users (user_id) ON DELETE RESTRICT,
    changed_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    comment         VARCHAR(1000),
    is_public       BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (from_status_id IS DISTINCT FROM to_status_id)
);
CREATE INDEX idx_history_request ON status_history (request_id, changed_at);

CREATE TABLE attachments (
    attachment_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id       BIGINT       NOT NULL REFERENCES service_requests (request_id) ON DELETE RESTRICT,
    uploaded_by      BIGINT       NOT NULL REFERENCES users (user_id) ON DELETE RESTRICT,
    file_name        VARCHAR(255) NOT NULL,
    stored_name      VARCHAR(100) NOT NULL UNIQUE,
    mime_type        VARCHAR(100) NOT NULL CHECK (mime_type IN ('application/pdf', 'image/jpeg', 'image/png')),
    size_bytes       INTEGER      NOT NULL CHECK (size_bytes BETWEEN 1 AND 5242880),
    checksum_sha256  CHAR(64)     NOT NULL,
    uploaded_at      TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE notifications (
    notification_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id          BIGINT      NOT NULL REFERENCES users (user_id) ON DELETE RESTRICT,
    request_id       BIGINT      REFERENCES service_requests (request_id) ON DELETE RESTRICT,
    channel          VARCHAR(10) NOT NULL CHECK (channel IN ('IN_APP', 'EMAIL')),
    message          VARCHAR(500) NOT NULL,
    is_read          BOOLEAN     NOT NULL DEFAULT FALSE,
    delivery_status  VARCHAR(10) NOT NULL DEFAULT 'PENDING' CHECK (delivery_status IN ('PENDING', 'SENT', 'FAILED')),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    sent_at          TIMESTAMPTZ
);
CREATE INDEX idx_notif_user ON notifications (user_id, is_read, created_at DESC);

CREATE TABLE audit_logs (
    log_id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    actor_user_id  BIGINT REFERENCES users (user_id) ON DELETE RESTRICT,
    action         VARCHAR(40) NOT NULL,
    entity_type    VARCHAR(40) NOT NULL,
    entity_id      BIGINT,
    detail         VARCHAR(1000),
    ip_address     INET,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_audit_time ON audit_logs (created_at);
CREATE INDEX idx_audit_entity ON audit_logs (entity_type, entity_id);

-- Audit log is append-only: reject UPDATE and DELETE
CREATE FUNCTION audit_logs_block_change() RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION 'audit_logs is append-only';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_audit_logs_append_only
    BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH ROW EXECUTE FUNCTION audit_logs_block_change();

-- Seed data
INSERT INTO roles (role_name) VALUES ('STUDENT'), ('OFFICER'), ('SUPERVISOR'), ('ADMINISTRATOR');

INSERT INTO request_statuses (status_id, status_name, is_final, sort_order) VALUES
    (1, 'New', FALSE, 1), (2, 'Assigned', FALSE, 2), (3, 'In progress', FALSE, 3),
    (4, 'Awaiting student', FALSE, 4), (5, 'Resolved', FALSE, 5), (6, 'Closed', TRUE, 6);

INSERT INTO departments (name, code) VALUES ('Registry', 'REG'), ('Finance', 'FIN');

INSERT INTO service_categories (department_id, name, description, target_days)
SELECT department_id, 'Registration enquiry', 'Questions about course registration', 3 FROM departments WHERE code = 'REG'
UNION ALL
SELECT department_id, 'Transcript request', 'Request for an academic transcript', 5 FROM departments WHERE code = 'REG'
UNION ALL
SELECT department_id, 'Fee statement', 'Request for a fee statement', 3 FROM departments WHERE code = 'FIN';

-- Nightly consistency check: expected result is no rows
-- SELECT r.request_id FROM service_requests r
-- JOIN LATERAL (SELECT to_status_id FROM status_history h WHERE h.request_id = r.request_id
--               ORDER BY changed_at DESC, history_id DESC LIMIT 1) last ON TRUE
-- WHERE r.current_status_id <> last.to_status_id;
