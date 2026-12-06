-- Збережені процедури/функції
CREATE OR REPLACE FUNCTION is_room_free(p_room INT, p_in DATE, p_out DATE) RETURNS BOOLEAN AS $$
  SELECT NOT EXISTS (SELECT 1 FROM bookings WHERE room_id=p_room AND status<>'cancelled' AND check_in < p_out AND check_out > p_in);
$$ LANGUAGE sql;

CREATE OR REPLACE FUNCTION create_booking(p_guest INT, p_room INT, p_in DATE, p_out DATE) RETURNS INT AS $$
DECLARE v_id INT;
BEGIN
  IF p_out <= p_in THEN RAISE EXCEPTION 'Дата виїзду має бути пізнішою за дату заїзду'; END IF;
  IF NOT is_room_free(p_room,p_in,p_out) THEN RAISE EXCEPTION 'Номер % зайнятий на вибрані дати', p_room; END IF;
  INSERT INTO bookings(guest_id,room_id,check_in,check_out) VALUES (p_guest,p_room,p_in,p_out) RETURNING booking_id INTO v_id;
  RETURN v_id;
END; $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION cancel_booking(p_booking INT) RETURNS VOID AS $$
BEGIN
  UPDATE bookings SET status='cancelled' WHERE booking_id=p_booking AND status IN ('confirmed','checked_in');
  IF NOT FOUND THEN RAISE EXCEPTION 'Бронювання % не можна скасувати', p_booking; END IF;
END; $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION find_free_rooms(p_city TEXT, p_in DATE, p_out DATE)
RETURNS TABLE(room_id INT, hotel TEXT, type_name TEXT, price NUMERIC) AS $$
  SELECT r.room_id, h.name::TEXT, t.type_name::TEXT, t.base_price
  FROM rooms r JOIN hotels h USING(hotel_id) JOIN room_types t USING(type_id)
  WHERE h.city=p_city AND is_room_free(r.room_id,p_in,p_out) ORDER BY t.base_price;
$$ LANGUAGE sql;

-- Тригери
CREATE OR REPLACE FUNCTION trg_calc_total() RETURNS TRIGGER AS $$
BEGIN
  SELECT (NEW.check_out-NEW.check_in)*t.base_price INTO NEW.total_price FROM rooms r JOIN room_types t USING(type_id) WHERE r.room_id=NEW.room_id;
  RETURN NEW;
END; $$ LANGUAGE plpgsql;
CREATE TRIGGER calc_total BEFORE INSERT ON bookings FOR EACH ROW EXECUTE FUNCTION trg_calc_total();

CREATE OR REPLACE FUNCTION trg_log_status() RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP='INSERT' THEN INSERT INTO booking_log(booking_id,action,new_status) VALUES (NEW.booking_id,'INSERT',NEW.status);
  ELSIF NEW.status IS DISTINCT FROM OLD.status THEN INSERT INTO booking_log(booking_id,action,old_status,new_status) VALUES (NEW.booking_id,'STATUS',OLD.status,NEW.status);
  END IF; RETURN NEW;
END; $$ LANGUAGE plpgsql;
CREATE TRIGGER log_status AFTER INSERT OR UPDATE ON bookings FOR EACH ROW EXECUTE FUNCTION trg_log_status();

-- Представлення
CREATE VIEW v_booking_details AS
SELECT b.booking_id, g.full_name AS guest, h.name AS hotel, h.city, r.room_number, t.type_name, b.check_in, b.check_out, b.status, b.total_price
FROM bookings b JOIN guests g USING(guest_id) JOIN rooms r USING(room_id) JOIN hotels h USING(hotel_id) JOIN room_types t USING(type_id);
CREATE VIEW v_hotel_revenue AS
SELECT h.name AS hotel, h.city, COUNT(b.booking_id) AS bookings, COALESCE(SUM(b.total_price),0) AS revenue
FROM hotels h LEFT JOIN rooms r USING(hotel_id) LEFT JOIN bookings b ON b.room_id=r.room_id AND b.status<>'cancelled' GROUP BY h.hotel_id,h.name,h.city;
