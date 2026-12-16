ALTER TABLE place_reviews
    ADD COLUMN IF NOT EXISTS companion_type VARCHAR(16),
    ADD COLUMN IF NOT EXISTS highlights JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS helpful_count INTEGER NOT NULL DEFAULT 0;

ALTER TABLE place_reviews
    DROP CONSTRAINT IF EXISTS ck_place_reviews_companion_type,
    ADD CONSTRAINT ck_place_reviews_companion_type
        CHECK (companion_type IS NULL OR companion_type IN ('SOLO', 'COUPLE', 'FAMILY', 'FRIENDS', 'BUSINESS'));

ALTER TABLE place_reviews
    DROP CONSTRAINT IF EXISTS ck_place_reviews_helpful_count,
    ADD CONSTRAINT ck_place_reviews_helpful_count
        CHECK (helpful_count >= 0);

CREATE TABLE IF NOT EXISTS place_review_media (
    id UUID PRIMARY KEY,
    review_id UUID NOT NULL REFERENCES place_reviews(id) ON DELETE CASCADE,
    public_id VARCHAR(300) NOT NULL,
    secure_url VARCHAR(1024) NOT NULL,
    width INTEGER,
    height INTEGER,
    sort_order SMALLINT NOT NULL DEFAULT 0 CHECK (sort_order BETWEEN 0 AND 3),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS idx_place_review_media_review_order
    ON place_review_media (review_id, sort_order ASC);

CREATE INDEX IF NOT EXISTS idx_place_review_place_helpful
    ON place_reviews (place_ref, helpful_count DESC, created_at DESC)
    WHERE status = 'PUBLISHED' AND deleted_at IS NULL;

