# ER-диаграмма

Схема базы данных проката спортивных товаров. Диаграмма отрисуется на GitHub автоматически.

```mermaid
erDiagram
    category ||--o{ item : "содержит"
    item ||--o{ unit : "имеет экземпляры"
    unit ||--o{ rental_item : "берут в заявке"
    unit ||--o{ booking : "резервируется"
    client ||--o{ rental : "оформляет"
    rental ||--o{ rental_item : "включает"
    rental ||--o{ booking : "создаёт резерв"
    employee ||--o{ rental : "подтверждает"

    category {
        serial id PK
        text name
        integer sort_order
    }

    item {
        serial id PK
        integer category_id FK
        text name
        text description
        numeric price_per_day
        numeric deposit
        text photo_path
        boolean is_visible
    }

    unit {
        serial id PK
        integer item_id FK
        text inventory_no
        text size
        unit_state state
    }

    client {
        serial id PK
        text full_name
        text phone
        date birth_date
        text note
    }

    employee {
        serial id PK
        text full_name
        text login
        text password_hash
        employee_role role
    }

    rental {
        serial id PK
        integer client_id FK
        integer employee_id FK
        date date_from
        date date_to
        rental_status status
        numeric rent_sum
        numeric deposit_sum
        text comment
        timestamptz created_at
    }

    rental_item {
        serial id PK
        integer rental_id FK
        integer unit_id FK
        numeric price_per_day
    }

    booking {
        serial id PK
        integer rental_id FK
        integer unit_id FK
        daterange period
    }
```

## Связи

| Связь | Кардинальность | Смысл |
|-------|----------------|-------|
| `category` → `item` | 1 : N | в категории несколько моделей |
| `item` → `unit` | 1 : N | у модели несколько экземпляров и размеров |
| `client` → `rental` | 1 : N | клиент оставляет несколько заявок |
| `rental` → `rental_item` | 1 : N | в заявке несколько позиций |
| `rental` → `booking` | 1 : N | подтверждённая заявка даёт резерв по каждой позиции |
| `unit` → `booking` | 1 : N | экземпляр занят в разные периоды |

## Ограничение против двойной брони

В `booking` действует ограничение `EXCLUDE USING gist (unit_id WITH =, period WITH &&)`: у одного экземпляра (`unit`) не может быть двух пересекающихся периодов. Это единственное место в схеме, где правило проверяет сама СУБД, а не код приложения.

Схему можно получить и в pgAdmin 4: правый клик по базе → ERD for Database.
