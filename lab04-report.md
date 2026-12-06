# Лабораторна робота 4. Розробка реляційної бази даних з простою інтеграцією

## Загальна інформація

**Здобувач освіти:** Морозюк Микола Вікторович  
**Група:** ІПЗ-32  
**Обраний рівень складності:** 2

## Виконання завдань

**Предметна область:** система бронювання готелів.

## Концептуальна модель (ER-діаграма)

Сутності: готелі, типи номерів, номери, гості, бронювання, платежі (6 основних сутностей) + службова таблиця логів.

![ER-діаграма](screenshots/er_diagram.png)

## Логічна схема і 3НФ

Усі атрибути атомарні (1НФ); неключові атрибути залежать від усього первинного ключа (2НФ — усі PK прості); транзитивних залежностей немає (3НФ): дані про тип номера винесено в `room_types`, про готель — у `hotels`, про оплату — у `payments`. Повні скрипти: `sql/01_schema.sql`, `sql/02_data.sql`, `sql/03_programmability.sql`.


### Фізична структура та тестові дані

#### 1. Таблиці та кількість рядків

```sql
SELECT 'hotels' t, count(*) FROM hotels UNION ALL SELECT 'room_types',count(*) FROM room_types UNION ALL SELECT 'rooms',count(*) FROM rooms
UNION ALL SELECT 'guests',count(*) FROM guests UNION ALL SELECT 'bookings',count(*) FROM bookings UNION ALL SELECT 'payments',count(*) FROM payments;
```

Пояснення: Мінімум 10 записів у кожній таблиці (у bookings — 12, у rooms — 30).

![Результат запиту 1](screenshots/q01.png)

#### 2. Обмеження цілісності: спроба некоректних даних

```sql
INSERT INTO hotels(name,city,address,stars) VALUES ('Тест','Київ','а',9);
INSERT INTO bookings(guest_id,room_id,check_in,check_out) VALUES (1,1,'2026-01-10','2026-01-05');
INSERT INTO guests(full_name,email) VALUES ('Дубль','moroziuk@example.com');
```

![Результат запиту 2](screenshots/q02.png)


### SQL-запити різної складності

#### 3. 1. Прості: готелі 4–5 зірок

```sql
SELECT name, city, stars FROM hotels WHERE stars >= 4 ORDER BY stars DESC, name;
```

![Результат запиту 3](screenshots/q03.png)

#### 4. 2. JOIN: номери з готелями та типами

```sql
SELECT h.name, r.room_number, t.type_name, t.base_price FROM rooms r JOIN hotels h USING(hotel_id) JOIN room_types t USING(type_id) WHERE h.city='Львів' ORDER BY t.base_price;
```

![Результат запиту 4](screenshots/q04.png)

#### 5. 3. Агрегація: кількість і сума бронювань по гостях

```sql
SELECT g.full_name, COUNT(b.booking_id) AS bookings, COALESCE(SUM(b.total_price),0) AS spent FROM guests g LEFT JOIN bookings b ON b.guest_id=g.guest_id AND b.status<>'cancelled' GROUP BY g.guest_id,g.full_name ORDER BY spent DESC;
```

![Результат запиту 5](screenshots/q05.png)

#### 6. 4. Підзапит: бронювання дорожчі за середнє

```sql
SELECT booking_id, total_price FROM bookings WHERE total_price > (SELECT AVG(total_price) FROM bookings) ORDER BY total_price DESC;
```

![Результат запиту 6](screenshots/q06.png)

#### 7. 5. Віконна функція: рейтинг готелів за доходом у місті

```sql
SELECT hotel, city, revenue, RANK() OVER (ORDER BY revenue DESC) AS rank FROM v_hotel_revenue ORDER BY rank LIMIT 6;
```

![Результат запиту 7](screenshots/q07.png)


### Рівень 2: процедури, тригери, представлення

#### 8. Процедура find_free_rooms: вільні номери в Києві

```sql
SELECT * FROM find_free_rooms('Київ','2026-12-20','2026-12-25');
```

![Результат запиту 8](screenshots/q08.png)

#### 9. Процедура create_booking: успішне і неуспішне створення

```sql
SELECT create_booking(3, 1, '2026-12-01', '2026-12-03') AS new_booking_id;
SELECT create_booking(4, 1, '2026-12-02', '2026-12-05');
```

Пояснення: Другий виклик відхилено: номер уже зайнятий на ці дати.

![Результат запиту 9](screenshots/q09.png)

#### 10. Тригер calc_total і логування (booking_log)

```sql
SELECT booking_id, check_in, check_out, total_price FROM bookings WHERE booking_id = (SELECT max(booking_id) FROM bookings);
SELECT cancel_booking((SELECT max(booking_id) FROM bookings));
SELECT * FROM booking_log ORDER BY log_id DESC LIMIT 3;
```

Пояснення: Сума розраховується тригером автоматично; зміни статусу фіксуються в журналі.

![Результат запиту 10](screenshots/q10.png)

#### 11. Процедура cancel_booking: повторне скасування

```sql
SELECT cancel_booking((SELECT max(booking_id) FROM bookings));
```

![Результат запиту 11](screenshots/q11.png)

#### 12. Представлення v_booking_details

```sql
SELECT * FROM v_booking_details ORDER BY booking_id DESC LIMIT 5;
```

![Результат запиту 12](screenshots/q12.png)

#### 13. Представлення v_hotel_revenue

```sql
SELECT * FROM v_hotel_revenue ORDER BY revenue DESC LIMIT 5;
```

![Результат запиту 13](screenshots/q13.png)


### Аналітичні запити з агрегацією

#### 14. Виручка за місяцями

```sql
SELECT to_char(check_in,'YYYY-MM') AS month, COUNT(*) AS bookings, SUM(total_price) AS revenue FROM bookings WHERE status<>'cancelled' GROUP BY 1 ORDER BY 1;
```

![Результат запиту 14](screenshots/q14.png)

#### 15. Заповнюваність і середня тривалість проживання по типах номерів

```sql
SELECT t.type_name, COUNT(b.booking_id) AS bookings, ROUND(AVG(b.check_out-b.check_in),1) AS avg_nights, SUM(b.total_price) AS revenue FROM room_types t JOIN rooms r USING(type_id) LEFT JOIN bookings b ON b.room_id=r.room_id AND b.status<>'cancelled' GROUP BY t.type_name HAVING COUNT(b.booking_id)>0 ORDER BY revenue DESC;
```

![Результат запиту 15](screenshots/q15.png)

#### 16. Платежі за способом оплати

```sql
SELECT method, COUNT(*) AS payments, SUM(amount) AS total, ROUND(AVG(amount),2) AS avg_payment FROM payments GROUP BY method ORDER BY total DESC;
```

![Результат запиту 16](screenshots/q16.png)


### Консольний застосунок (Python)

Файл `app/cli.py` реалізує CRUD: перегляд, додавання, оновлення та видалення гостей, пошук вільних номерів і створення/скасування бронювань.

![Консольний застосунок](screenshots/cli.png)

## Вебзастосунок (Flask)

`app/web.py` + шаблони `app/templates/*.html`: аналітика, гості, бронювання; серверна валідація (довжина ПІБ, формат email, порядок дат, зайнятість номера). Запуск: `pip install flask psycopg2-binary && python app/web.py`.

**Головна: аналітика**

![Головна: аналітика](screenshots/web1_index.png)

**Гості (валідація email)**

![Гості (валідація email)](screenshots/web2_guests.png)

**Бронювання**

![Бронювання](screenshots/web3_bookings.png)


## Висновки

Спроєктовано БД бронювання готелів у 3НФ (6 сутностей), реалізовано в PostgreSQL з обмеженнями цілісності, наповнено даними, створено 8 запитів різної складності, 4 функції/процедури, 2 тригери, 2 представлення, консольний застосунок на Python та вебзастосунок на Flask із серверною валідацією.

**Самооцінка**: 4

**Обґрунтування**: виконано рівні 1 і 2; рівень 3 не виконувався.
