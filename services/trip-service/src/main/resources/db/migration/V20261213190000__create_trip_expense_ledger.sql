CREATE TABLE IF NOT EXISTS trip_expense_ledgers (
    trip_id                  UUID PRIMARY KEY REFERENCES trips(id) ON DELETE CASCADE,
    currency                 VARCHAR(3)  NOT NULL,
    transfer_rounding_minor  BIGINT      NOT NULL CHECK (transfer_rounding_minor >= 1),
    revision                 BIGINT      NOT NULL DEFAULT 0,
    locked_at                TIMESTAMPTZ NULL,
    created_at               TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at               TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS trip_expense_participants (
    id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id                   UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    kind                      VARCHAR(8)   NOT NULL,
    user_id                   UUID         NULL,
    display_name              VARCHAR(80)  NULL,
    age_group                 VARCHAR(8)   NULL,
    default_weight            NUMERIC(6,3) NOT NULL DEFAULT 1.000,
    settle_via_participant_id UUID         NULL REFERENCES trip_expense_participants(id),
    managed_by_user_id        UUID         NULL,
    status                    VARCHAR(8)   NOT NULL DEFAULT 'ACTIVE',
    sort_order                INT          NOT NULL,
    created_at                TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at                TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_part_kind CHECK (
        (kind = 'MEMBER' AND user_id IS NOT NULL) OR
        (kind = 'GUEST'  AND user_id IS NULL AND display_name IS NOT NULL
                         AND managed_by_user_id IS NOT NULL AND settle_via_participant_id IS NOT NULL)
    ),
    CONSTRAINT chk_part_status CHECK (status IN ('ACTIVE', 'LEFT')),
    CONSTRAINT chk_part_age_group CHECK (age_group IS NULL OR age_group IN ('ADULT', 'CHILD', 'SENIOR')),
    CONSTRAINT chk_part_weight CHECK (default_weight > 0 AND default_weight <= 100),
    CONSTRAINT chk_part_not_self CHECK (settle_via_participant_id IS NULL OR settle_via_participant_id <> id)
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_part_trip_user
    ON trip_expense_participants(trip_id, user_id) WHERE user_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_part_trip ON trip_expense_participants(trip_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_part_settle_via
    ON trip_expense_participants(settle_via_participant_id) WHERE settle_via_participant_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS trip_expenses (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id              UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    created_by_user_id   UUID         NOT NULL,
    client_request_id    UUID         NOT NULL,
    payer_participant_id UUID         NOT NULL REFERENCES trip_expense_participants(id),
    title                VARCHAR(120) NOT NULL,
    category             VARCHAR(16)  NOT NULL,
    amount_minor         BIGINT       NOT NULL,
    currency             VARCHAR(3)   NOT NULL,
    spent_at             TIMESTAMPTZ  NOT NULL,
    visibility           VARCHAR(8)   NOT NULL,
    split_method         VARCHAR(10)  NOT NULL,
    note                 VARCHAR(500) NULL,
    version              BIGINT       NOT NULL DEFAULT 0,
    deleted_at           TIMESTAMPTZ  NULL,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_exp_amount CHECK (amount_minor > 0 AND amount_minor <= 1000000000000),
    CONSTRAINT chk_exp_visibility CHECK (visibility IN ('GROUP', 'PERSONAL')),
    CONSTRAINT chk_exp_method CHECK (split_method IN ('SHARES', 'EXACT', 'ITEMIZED')),
    CONSTRAINT chk_exp_category CHECK (category IN ('FOOD', 'LODGING', 'TRANSPORT', 'TICKET', 'SHOPPING', 'OTHER')),
    CONSTRAINT uq_exp_idem UNIQUE (trip_id, created_by_user_id, client_request_id)
);
CREATE INDEX IF NOT EXISTS idx_exp_trip_group
    ON trip_expenses(trip_id, spent_at DESC) WHERE deleted_at IS NULL AND visibility = 'GROUP';
CREATE INDEX IF NOT EXISTS idx_exp_trip_personal
    ON trip_expenses(trip_id, created_by_user_id, spent_at DESC) WHERE deleted_at IS NULL AND visibility = 'PERSONAL';
CREATE INDEX IF NOT EXISTS idx_exp_payer ON trip_expenses(payer_participant_id);

CREATE TABLE IF NOT EXISTS trip_expense_items (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    expense_id   UUID NOT NULL REFERENCES trip_expenses(id) ON DELETE CASCADE,
    kind         VARCHAR(8)   NOT NULL,
    label        VARCHAR(120) NOT NULL,
    amount_minor BIGINT       NOT NULL CHECK (amount_minor >= 0),
    sort_order   INT          NOT NULL,
    CONSTRAINT chk_item_kind CHECK (kind IN ('ITEM', 'FEE', 'DISCOUNT'))
);
CREATE INDEX IF NOT EXISTS idx_item_expense ON trip_expense_items(expense_id, sort_order);

CREATE TABLE IF NOT EXISTS trip_expense_item_shares (
    item_id          UUID NOT NULL REFERENCES trip_expense_items(id) ON DELETE CASCADE,
    participant_id   UUID NOT NULL REFERENCES trip_expense_participants(id),
    weight           NUMERIC(6,3) NOT NULL CHECK (weight > 0 AND weight <= 100),
    item_share_minor BIGINT       NOT NULL CHECK (item_share_minor >= 0),
    PRIMARY KEY (item_id, participant_id)
);
CREATE INDEX IF NOT EXISTS idx_item_share_participant ON trip_expense_item_shares(participant_id);

CREATE TABLE IF NOT EXISTS trip_expense_shares (
    expense_id                UUID NOT NULL REFERENCES trip_expenses(id) ON DELETE CASCADE,
    participant_id            UUID NOT NULL REFERENCES trip_expense_participants(id),
    weight                    NUMERIC(6,3) NULL,
    share_minor               BIGINT NOT NULL CHECK (share_minor >= 0),
    rounding_adjustment_minor BIGINT NOT NULL DEFAULT 0,
    PRIMARY KEY (expense_id, participant_id)
);
CREATE INDEX IF NOT EXISTS idx_share_participant ON trip_expense_shares(participant_id);

CREATE TABLE IF NOT EXISTS trip_settlements (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id             UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    client_request_id   UUID NOT NULL,
    from_participant_id UUID NOT NULL REFERENCES trip_expense_participants(id),
    to_participant_id   UUID NOT NULL REFERENCES trip_expense_participants(id),
    amount_minor        BIGINT NOT NULL CHECK (amount_minor > 0 AND amount_minor <= 1000000000000),
    status              VARCHAR(24) NOT NULL,
    note                VARCHAR(300) NULL,
    recorded_by_user_id UUID NOT NULL,
    resolved_by_user_id UUID NULL,
    resolved_at         TIMESTAMPTZ NULL,
    version             BIGINT NOT NULL DEFAULT 0,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_settle_status CHECK (status IN ('PENDING_CONFIRMATION', 'CONFIRMED', 'REJECTED', 'CANCELLED')),
    CONSTRAINT chk_settle_diff CHECK (from_participant_id <> to_participant_id),
    CONSTRAINT uq_settle_idem UNIQUE (trip_id, recorded_by_user_id, client_request_id)
);
CREATE INDEX IF NOT EXISTS idx_settle_trip ON trip_settlements(trip_id, status);
CREATE INDEX IF NOT EXISTS idx_settle_from ON trip_settlements(from_participant_id);
CREATE INDEX IF NOT EXISTS idx_settle_to ON trip_settlements(to_participant_id);

CREATE TABLE IF NOT EXISTS trip_expense_audit_events (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id       UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    actor_user_id UUID NOT NULL,
    action        VARCHAR(32) NOT NULL,
    entity_type   VARCHAR(16) NOT NULL,
    entity_id     UUID NOT NULL,
    personal      BOOLEAN NOT NULL DEFAULT FALSE,
    diff          JSONB NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_audit_trip ON trip_expense_audit_events(trip_id, created_at DESC);
