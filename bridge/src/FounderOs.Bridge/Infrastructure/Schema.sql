PRAGMA journal_mode = WAL;

CREATE TABLE IF NOT EXISTS jobs (
    id TEXT PRIMARY KEY,
    project_id TEXT NOT NULL,
    stage TEXT NOT NULL CHECK (stage IN ('research')),
    input TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('queued', 'running', 'waitingGate', 'approved', 'rejected', 'failed', 'cancelled')),
    session_id TEXT,
    result TEXT,
    error TEXT,
    decision_note TEXT,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS jobs_project_created ON jobs (project_id, created_at);
CREATE INDEX IF NOT EXISTS jobs_status_created ON jobs (status, created_at);

CREATE TABLE IF NOT EXISTS events (
    job_id TEXT NOT NULL REFERENCES jobs (id),
    seq INTEGER NOT NULL,
    ts INTEGER NOT NULL,
    agent TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('status', 'message', 'tool', 'gate', 'result', 'error')),
    text TEXT NOT NULL,
    PRIMARY KEY (job_id, seq)
);

CREATE TRIGGER IF NOT EXISTS events_no_update BEFORE UPDATE ON events
BEGIN
    SELECT RAISE(ABORT, 'events are append-only');
END;

CREATE TRIGGER IF NOT EXISTS events_no_delete BEFORE DELETE ON events
BEGIN
    SELECT RAISE(ABORT, 'events are append-only');
END;
