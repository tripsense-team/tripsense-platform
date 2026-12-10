-- Add optional trip ownership & explicit link status to hotel, restaurant, and rental bookings
ALTER TABLE hotel_booking
    ADD COLUMN IF NOT EXISTS trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS trip_link_status VARCHAR(16) NOT NULL DEFAULT 'AUTO';

ALTER TABLE hotel_booking DROP CONSTRAINT IF EXISTS chk_hotel_booking_trip_link_status;
ALTER TABLE hotel_booking ADD CONSTRAINT chk_hotel_booking_trip_link_status
    CHECK (trip_link_status IN ('AUTO', 'LINKED', 'UNLINKED'));

CREATE INDEX IF NOT EXISTS idx_hotel_booking_customer_trip
    ON hotel_booking(customer_id, trip_id);

ALTER TABLE restaurant_reservation_request
    ADD COLUMN IF NOT EXISTS trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS trip_link_status VARCHAR(16) NOT NULL DEFAULT 'AUTO';

ALTER TABLE restaurant_reservation_request DROP CONSTRAINT IF EXISTS chk_restaurant_res_trip_link_status;
ALTER TABLE restaurant_reservation_request ADD CONSTRAINT chk_restaurant_res_trip_link_status
    CHECK (trip_link_status IN ('AUTO', 'LINKED', 'UNLINKED'));

CREATE INDEX IF NOT EXISTS idx_restaurant_res_customer_trip
    ON restaurant_reservation_request(customer_id, trip_id);

ALTER TABLE rental_booking_order
    ADD COLUMN IF NOT EXISTS trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS trip_link_status VARCHAR(16) NOT NULL DEFAULT 'AUTO';

ALTER TABLE rental_booking_order DROP CONSTRAINT IF EXISTS chk_rental_booking_trip_link_status;
ALTER TABLE rental_booking_order ADD CONSTRAINT chk_rental_booking_trip_link_status
    CHECK (trip_link_status IN ('AUTO', 'LINKED', 'UNLINKED'));

CREATE INDEX IF NOT EXISTS idx_rental_booking_customer_trip
    ON rental_booking_order(customer_id, trip_id);
