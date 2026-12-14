-- ПрокатСпорт: схема базы данных
-- PostgreSQL 16
--
-- Скрипт создаёт таблицы, типы и ограничения для сайта проката
-- спортивных товаров. Запуск:
--   createdb prokat
--   psql -d prokat -f database/schema.sql

BEGIN;

-- нужен для сравнения целых чисел в ограничении EXCLUDE
CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE rental_status AS ENUM ('new', 'confirmed', 'issued', 'returned', 'cancelled');
CREATE TYPE unit_state    AS ENUM ('active', 'written_off');
CREATE TYPE employee_role AS ENUM ('admin', 'manager');

-- Категории каталога
CREATE TABLE category (
    id         serial PRIMARY KEY,
    name       text NOT NULL UNIQUE,
    sort_order integer NOT NULL DEFAULT 0
);

-- Позиция каталога: модель, которую видит клиент
CREATE TABLE item (
    id            serial PRIMARY KEY,
    category_id   integer NOT NULL REFERENCES category (id),
    name          text NOT NULL,
    description   text,
    price_per_day numeric(10, 2) NOT NULL CHECK (price_per_day >= 0),
    deposit       numeric(10, 2) NOT NULL DEFAULT 0 CHECK (deposit >= 0),
    photo_path    text,
    is_visible    boolean NOT NULL DEFAULT true
);

-- Конкретный экземпляр инвентаря: именно его резервирует бронь
CREATE TABLE unit (
    id           serial PRIMARY KEY,
    item_id      integer NOT NULL REFERENCES item (id) ON DELETE CASCADE,
    inventory_no text NOT NULL UNIQUE,
    size         text,
    state        unit_state NOT NULL DEFAULT 'active'
);

-- Клиенты. Совершеннолетие проверяется на стороне приложения:
-- в CHECK нельзя ссылаться на текущую дату.
CREATE TABLE client (
    id         serial PRIMARY KEY,
    full_name  text NOT NULL,
    phone      text NOT NULL,
    birth_date date,
    note       text
);

-- Сотрудники: администратор и менеджер
CREATE TABLE employee (
    id            serial PRIMARY KEY,
    full_name     text NOT NULL,
    login         text NOT NULL UNIQUE,
    password_hash text NOT NULL,
    role          employee_role NOT NULL DEFAULT 'admin'
);

-- Заявка на аренду
CREATE TABLE rental (
    id          serial PRIMARY KEY,
    client_id   integer NOT NULL REFERENCES client (id),
    employee_id integer REFERENCES employee (id),
    date_from   date NOT NULL,
    date_to     date NOT NULL,
    status      rental_status NOT NULL DEFAULT 'new',
    rent_sum    numeric(10, 2) NOT NULL DEFAULT 0 CHECK (rent_sum >= 0),
    deposit_sum numeric(10, 2) NOT NULL DEFAULT 0 CHECK (deposit_sum >= 0),
    comment     text,
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT rental_dates CHECK (date_to >= date_from)
);

-- Позиции заявки: какой экземпляр и по какой цене берут
CREATE TABLE rental_item (
    id            serial PRIMARY KEY,
    rental_id     integer NOT NULL REFERENCES rental (id) ON DELETE CASCADE,
    unit_id       integer NOT NULL REFERENCES unit (id),
    price_per_day numeric(10, 2) NOT NULL CHECK (price_per_day >= 0),
    UNIQUE (rental_id, unit_id)
);

-- Занятые периоды. Пересечение дат по одному экземпляру
-- запрещает сама база, поэтому две заявки на одни дни
-- не могут пройти одновременно.
--
-- Период записывается полуинтервалом [дата выдачи, дата возврата):
-- вещь, сданную 14-го, можно выдать следующему клиенту в тот же день.
-- Для строгого учёта '[]' замените границу при вставке:
--   daterange(date_from, date_to, '[]')
CREATE TABLE booking (
    id        serial PRIMARY KEY,
    rental_id integer NOT NULL REFERENCES rental (id) ON DELETE CASCADE,
    unit_id   integer NOT NULL REFERENCES unit (id),
    period    daterange NOT NULL,
    CONSTRAINT booking_no_overlap
        EXCLUDE USING gist (unit_id WITH =, period WITH &&)
);

CREATE INDEX item_category_idx  ON item (category_id);
CREATE INDEX unit_item_idx      ON unit (item_id);
CREATE INDEX rental_status_idx  ON rental (status);
CREATE INDEX rental_dates_idx   ON rental (date_from, date_to);
CREATE INDEX rental_client_idx  ON rental (client_id);
CREATE INDEX booking_rental_idx ON booking (rental_id);

-- Категории из макета
INSERT INTO category (name, sort_order) VALUES
    ('Лыжи', 1),
    ('Сноуборды', 2),
    ('Коньки', 3),
    ('Велосипеды', 4),
    ('Туризм', 5);

COMMIT;
