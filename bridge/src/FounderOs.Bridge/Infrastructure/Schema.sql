-- Şema v6 (boş veritabanı). v1 → v2 → v3 → v4 → v5 → v6 geçişleri: Migrations.cs. Sürüm PRAGMA user_version ile tutulur.

CREATE TABLE projects (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    idea TEXT NOT NULL,
    created_at INTEGER NOT NULL,
    archived_at INTEGER,
    source_idea_id TEXT
);

CREATE INDEX projects_created ON projects (created_at);

CREATE TABLE jobs (
    id TEXT PRIMARY KEY,
    project_id TEXT NOT NULL REFERENCES projects (id),
    stage TEXT NOT NULL CHECK (stage IN ('research', 'scope', 'plan', 'spec', 'develop', 'verify', 'review', 'merge')),
    input TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('queued', 'running', 'waitingGate', 'approved', 'rejected', 'revised', 'failed', 'cancelled', 'done')),
    session_id TEXT,
    result TEXT,
    error TEXT,
    decision_note TEXT,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    feature_seq INTEGER,
    reason TEXT NOT NULL DEFAULT 'initial' CHECK (reason IN ('initial', 'verifyFix', 'reviewFix', 'userFix', 'revise')),
    note TEXT,
    branch TEXT,
    model TEXT,
    usage TEXT,
    quality TEXT
);

CREATE INDEX jobs_project_created ON jobs (project_id, created_at);
CREATE INDEX jobs_status_created ON jobs (status, created_at);

CREATE TABLE features (
    project_id TEXT NOT NULL REFERENCES projects (id),
    seq INTEGER NOT NULL,
    kind TEXT NOT NULL CHECK (kind IN ('feature', 'fix', 'request')),
    title TEXT NOT NULL,
    summary TEXT NOT NULL,
    ref_seq INTEGER,
    created_at INTEGER NOT NULL,
    dropped_at INTEGER,
    PRIMARY KEY (project_id, seq)
);

CREATE TABLE goals (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    horizon TEXT NOT NULL CHECK (horizon IN ('day', 'week', 'month', 'quarter')),
    created_at INTEGER NOT NULL,
    archived_at INTEGER
);

CREATE INDEX goals_active ON goals (archived_at, horizon, created_at);

CREATE TABLE events (
    job_id TEXT NOT NULL REFERENCES jobs (id),
    seq INTEGER NOT NULL,
    ts INTEGER NOT NULL,
    agent TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('status', 'message', 'tool', 'gate', 'result', 'error')),
    text TEXT NOT NULL,
    PRIMARY KEY (job_id, seq)
);

CREATE TRIGGER events_no_update BEFORE UPDATE ON events
BEGIN
    SELECT RAISE(ABORT, 'events are append-only');
END;

CREATE TRIGGER events_no_delete BEFORE DELETE ON events
BEGIN
    SELECT RAISE(ABORT, 'events are append-only');
END;
