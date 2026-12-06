INSERT INTO hotels (name,city,address,stars) VALUES
('Готель «Київ»','Київ','вул. Хрещатик, 1',4),('Grand Lviv','Львів','пл. Ринок, 10',5),('Карпатська гостинність','Яремче','вул. Свободи, 25',3),
('Чорноморський','Одеса','Приморський бул., 5',4),('Луцьк Центр','Луцьк','просп. Волі, 12',3),('Харків Палас','Харків','пл. Свободи, 3',5),
('Дніпровські зорі','Дніпро','просп. Яворницького, 40',4),('Затишок','Умань','вул. Європейська, 8',2),('Тиса','Ужгород','наб. Незалежності, 14',3),('Поліський двір','Рівне','вул. Соборна, 30',3);
INSERT INTO room_types (type_name,capacity,base_price) VALUES
('Стандарт',2,1200),('Покращений',2,1800),('Люкс',3,3200),('Сімейний',4,2500),('Економ',1,700),('Апартаменти',4,4200),('Студія',2,2100),('Пентхаус',4,7500),('Двомісний ТВІН',2,1500),('Бізнес',2,2600);
INSERT INTO rooms (hotel_id,type_id,room_number,floor) SELECT h, ((h+r) % 10)+1, (100*r+h)::text, r FROM generate_series(1,10) h, generate_series(1,3) r;
INSERT INTO guests (full_name,email,phone) VALUES
('Морозюк Микола','moroziuk@example.com','+380501110001'),('Петренко Олена','petrenko@example.com','+380501110002'),('Коваль Андрій','koval@example.com','+380501110003'),
('Шевчук Ірина','shevchuk@example.com','+380501110004'),('Бондар Олег','bondar@example.com','+380501110005'),('Мельник Софія','melnyk@example.com','+380501110006'),
('Ткачук Дмитро','tkachuk@example.com','+380501110007'),('Кравець Марія','kravets@example.com','+380501110008'),('Лисенко Павло','lysenko@example.com','+380501110009'),('Гончар Анна','honchar@example.com','+380501110010');
INSERT INTO bookings (guest_id,room_id,check_in,check_out,status) VALUES
(1,1,'2025-03-01','2025-03-04','completed'),(2,5,'2025-03-10','2025-03-12','completed'),(3,8,'2025-04-02','2025-04-07','completed'),(4,12,'2025-04-15','2025-04-18','completed'),
(5,15,'2025-05-01','2025-05-05','completed'),(6,3,'2025-05-20','2025-05-22','cancelled'),(7,20,'2025-06-01','2025-06-08','completed'),(8,22,'2025-06-12','2025-06-14','completed'),
(9,25,'2025-07-01','2025-07-10','completed'),(10,28,'2025-07-15','2025-07-17','confirmed'),(1,2,'2026-12-20','2026-12-27','confirmed'),(2,6,'2026-12-28','2027-01-03','confirmed');
UPDATE bookings b SET total_price = (b.check_out-b.check_in)*t.base_price FROM rooms r JOIN room_types t ON t.type_id=r.type_id WHERE r.room_id=b.room_id;
INSERT INTO payments (booking_id,amount,method) SELECT booking_id, total_price, (ARRAY['card','cash','transfer'])[1+booking_id%3] FROM bookings WHERE status IN ('completed','confirmed');
