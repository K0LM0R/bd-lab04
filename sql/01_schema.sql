-- Предметна область: система бронювання готелів
DROP TABLE IF EXISTS payments, bookings, rooms, room_types, guests, hotels CASCADE;
DROP TABLE IF EXISTS booking_log CASCADE;

CREATE TABLE hotels (
  hotel_id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  city VARCHAR(50) NOT NULL,
  address VARCHAR(150) NOT NULL,
  stars SMALLINT NOT NULL CHECK (stars BETWEEN 1 AND 5)
);
CREATE TABLE room_types (
  type_id SERIAL PRIMARY KEY,
  type_name VARCHAR(50) NOT NULL UNIQUE,
  capacity SMALLINT NOT NULL CHECK (capacity > 0),
  base_price NUMERIC(10,2) NOT NULL CHECK (base_price > 0)
);
CREATE TABLE rooms (
  room_id SERIAL PRIMARY KEY,
  hotel_id INT NOT NULL REFERENCES hotels(hotel_id) ON DELETE CASCADE,
  type_id INT NOT NULL REFERENCES room_types(type_id),
  room_number VARCHAR(10) NOT NULL,
  floor SMALLINT NOT NULL CHECK (floor >= 0),
  UNIQUE (hotel_id, room_number)
);
CREATE TABLE guests (
  guest_id SERIAL PRIMARY KEY,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE CHECK (email LIKE '%@%'),
  phone VARCHAR(20),
  registered_at DATE NOT NULL DEFAULT CURRENT_DATE
);
CREATE TABLE bookings (
  booking_id SERIAL PRIMARY KEY,
  guest_id INT NOT NULL REFERENCES guests(guest_id) ON DELETE RESTRICT,
  room_id INT NOT NULL REFERENCES rooms(room_id) ON DELETE RESTRICT,
  check_in DATE NOT NULL,
  check_out DATE NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'confirmed' CHECK (status IN ('confirmed','checked_in','completed','cancelled')),
  total_price NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (total_price >= 0),
  created_at TIMESTAMP NOT NULL DEFAULT now(),
  CONSTRAINT chk_dates CHECK (check_out > check_in)
);
CREATE TABLE payments (
  payment_id SERIAL PRIMARY KEY,
  booking_id INT NOT NULL REFERENCES bookings(booking_id) ON DELETE CASCADE,
  amount NUMERIC(10,2) NOT NULL CHECK (amount > 0),
  method VARCHAR(20) NOT NULL CHECK (method IN ('card','cash','transfer')),
  paid_at TIMESTAMP NOT NULL DEFAULT now()
);
CREATE TABLE booking_log (
  log_id SERIAL PRIMARY KEY,
  booking_id INT,
  action VARCHAR(20),
  old_status VARCHAR(20),
  new_status VARCHAR(20),
  logged_at TIMESTAMP DEFAULT now()
);
CREATE INDEX idx_bookings_guest ON bookings(guest_id);
CREATE INDEX idx_bookings_room_dates ON bookings(room_id, check_in, check_out);
CREATE INDEX idx_rooms_hotel ON rooms(hotel_id);
CREATE INDEX idx_payments_booking ON payments(booking_id);
