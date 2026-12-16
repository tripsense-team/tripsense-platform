ALTER TABLE trip_expenses ADD CONSTRAINT uq_trip_expenses_trip_id UNIQUE (trip_id, id);

CREATE TABLE trip_expense_comments (
    id UUID PRIMARY KEY,
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    expense_id UUID NULL,
    author_user_id UUID NOT NULL,
    client_request_id UUID NOT NULL,
    request_hash VARCHAR(64) NOT NULL,
    content VARCHAR(1000) NULL,
    version BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    edited_at TIMESTAMPTZ NULL,
    deleted_at TIMESTAMPTZ NULL,
    deleted_by_user_id UUID NULL,
    FOREIGN KEY (trip_id, expense_id) REFERENCES trip_expenses(trip_id, id),
    UNIQUE (trip_id, author_user_id, client_request_id),
    CHECK ((deleted_at IS NULL AND content IS NOT NULL AND char_length(btrim(content)) BETWEEN 1 AND 1000)
        OR (deleted_at IS NOT NULL AND content IS NULL))
);
CREATE INDEX idx_expense_comments_thread ON trip_expense_comments(trip_id, expense_id, created_at, id);
CREATE INDEX idx_expense_comments_count ON trip_expense_comments(trip_id, expense_id) WHERE deleted_at IS NULL;

CREATE TABLE trip_expense_finalizations (
    id UUID PRIMARY KEY,
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    client_request_id UUID NOT NULL,
    request_hash VARCHAR(64) NOT NULL,
    revision BIGINT NOT NULL,
    created_by_user_id UUID NOT NULL,
    snapshot_version SMALLINT NOT NULL DEFAULT 1,
    snapshot JSONB NOT NULL CHECK (jsonb_typeof(snapshot) = 'object'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (trip_id, id), UNIQUE (trip_id, client_request_id)
);
CREATE INDEX idx_expense_finalizations_history ON trip_expense_finalizations(trip_id, created_at DESC, id DESC);

ALTER TABLE trip_expense_ledgers ADD COLUMN current_finalization_id UUID NULL;
ALTER TABLE trip_expense_ledgers ADD CONSTRAINT fk_ledger_finalization
    FOREIGN KEY (trip_id, current_finalization_id) REFERENCES trip_expense_finalizations(trip_id, id);
