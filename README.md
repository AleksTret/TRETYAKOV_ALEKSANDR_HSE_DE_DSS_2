# TRETYAKOV_ALEKSANDR_HSE_DE_DSS_2

Итоговое домашнее задание по курсу «Системы хранения данных».

## Задание

Построить слой DDS (detail data storage) по методологии **Data Vault 2.0** для бенчмарка **TPC-H** с использованием **Trino** и **PostgreSQL**.

- Источник данных: встроенный TPC-H-коннектор Trino, схема `tiny` (`tpch.tiny.*`).
- Приёмник: PostgreSQL, база `tpch`, схема `dds`.
- Обработка: SQL-запросы выполняются в Trino; физически таблицы DDS создаются и наполняются в PostgreSQL.

## Архитектура

```
tpch.tiny.* (Trino TPC-H connector)
        │
        ▼
     Trino (SQL-обработка: хеши, anti-join, join)
        │
        ▼
postgresql.dds.* (PostgreSQL, схема dds)
```

| Компонент | Роль |
|---|---|
| Trino (порт 8080) | SQL-движок, через который выполняется весь код |
| `tpch.tiny.*` | Источник данных (read-only, генерируется TPC-H-коннектором) |
| PostgreSQL (порт 5432, БД `tpch`) | Физическое хранилище DDS |
| `postgresql.dds.*` | Таблицы Data Vault (хабы, линки, сателлиты), видимые из Trino |

## Модель Data Vault

### Соглашения

- **Хеш-ключи**: `to_hex(md5(to_utf8(cast(<BK> as varchar))))` — 32-символьная hex-строка, тип `char(32)`.
- **`load_date`**: `timestamp`, время загрузки.
- **`record_source`**: `varchar(100)`, имя источника (`tpch.tiny.<table>`).
- **`hashdiff`** (только в сателлитах): `char(32)`, хеш всех атрибутов сателлита.
- **Логические PK**:
  - хаб — hash-ключ;
  - линк — link hash-ключ;
  - сателлит — `(parent_hk, load_date)`.
- **Физические PK-ограничения не создаются**: Trino не поддерживает `CONSTRAINT ... PRIMARY KEY` в `CREATE TABLE`. Уникальность обеспечивается идемпотентной загрузкой (anti-join `LEFT JOIN ... WHERE ... IS NULL`).
- **Имена колонок TPC-H**: используются `SIMPLIFIED`-имена коннектора Trino (`regionkey`, `nationkey`, `custkey`, `suppkey`, `partkey`, `orderkey`, `linenumber` и т.д., без префиксов `r_`, `n_`, `c_`).

### Хабы (6)

| Хаб | Бизнес-ключ | Источник |
|---|---|---|
| `hub_region` | `regionkey` | `tpch.tiny.region` |
| `hub_nation` | `nationkey` | `tpch.tiny.nation` |
| `hub_customer` | `custkey` | `tpch.tiny.customer` |
| `hub_supplier` | `suppkey` | `tpch.tiny.supplier` |
| `hub_part` | `partkey` | `tpch.tiny.part` |
| `hub_orders` | `orderkey` | `tpch.tiny.orders` |

### Линки (6)

| Линк | Родители | Источник |
|---|---|---|
| `link_nation_region` | nation → region | `tpch.tiny.nation` |
| `link_customer_nation` | customer → nation | `tpch.tiny.customer` |
| `link_supplier_nation` | supplier → nation | `tpch.tiny.supplier` |
| `link_orders_customer` | orders → customer | `tpch.tiny.orders` |
| `link_partsupp` | part, supplier | `tpch.tiny.partsupp` |
| `link_lineitem` | orders, part, supplier (+ `linenumber`) | `tpch.tiny.lineitem` |

### Сателлиты (8)

| Сателлит | Родитель | Атрибуты |
|---|---|---|
| `sat_region` | `hub_region` | `name`, `comment` |
| `sat_nation` | `hub_nation` | `name`, `comment` |
| `sat_customer` | `hub_customer` | `name`, `address`, `phone`, `acctbal`, `mktsegment`, `comment` |
| `sat_supplier` | `hub_supplier` | `name`, `address`, `phone`, `acctbal`, `comment` |
| `sat_part` | `hub_part` | `name`, `mfgr`, `brand`, `type`, `size`, `container`, `retailprice`, `comment` |
| `sat_orders` | `hub_orders` | `orderstatus`, `totalprice`, `orderdate`, `orderpriority`, `clerk`, `shippriority`, `comment` |
| `sat_partsupp` | `link_partsupp` | `availqty`, `supplycost`, `comment` |
| `sat_lineitem` | `link_lineitem` | `quantity`, `extendedprice`, `discount`, `tax`, `returnflag`, `linestatus`, `shipdate`, `commitdate`, `receiptdate`, `shipinstruct`, `shipmode`, `comment` |

### Замечания по модели

- `partsupp` — M:N-связь part ↔ supplier с атрибутами; оформлена как `link_partsupp` + `sat_partsupp`, без отдельного хаба.
- `lineitem` — многородительский линк `link_lineitem` (orders, part, supplier) + `linenumber` как degenerate attribute; `sat_lineitem` висит на `link_lineitem`.
- Все FK TPC-H покрыты: nation→region, customer→nation, supplier→nation, orders→customer, partsupp→part/supplier, lineitem→orders/part/supplier.

## Файлы

| Файл | Назначение | Как запускать |
|---|---|---|
| `sql/01_ddl_dds.sql` | Создание схемы `dds` и 20 таблиц | Trino CLI (см. ниже) |
| `sql/02_load_full.sql` | Полная загрузка `tpch.tiny` → `dds` | Trino CLI (см. ниже) |
| `sql/03_load_by_day.sql` | Загрузка за день (параметр `:load_date`) | DBeaver, по одному `INSERT` |

## Запуск

### 1. Поднять окружение

```powershell
cd C:\Documents\Edu\DSS\TRETYAKOV_ALEKSANDR_HSE_DE_DSS_2
docker compose up -d
docker ps
```

Ожидаем контейнеры `trino` (порт 8080) и `postgres` (порт 5432).

### 2. Создать схему и таблицы (через Trino CLI)

```powershell
Get-Content sql\01_ddl_dds.sql -Raw | docker exec -i trino trino --user guest
```

Проверка:

```powershell
docker exec -it trino trino --user guest --execute "SHOW TABLES FROM postgresql.dds;"
```

Ожидаем 20 таблиц.

### 3. Полная загрузка (через Trino CLI)

```powershell
Get-Content sql\02_load_full.sql -Raw | docker exec -i trino trino --user guest
```

Повторный запуск идемпотентен — все `INSERT: 0 rows`.

### 4. Загрузка за день (через DBeaver)

Trino не поддерживает multi-statement через JDBC, поэтому в DBeaver каждый `INSERT` выполняется отдельно:

1. Открыть `sql/03_load_by_day.sql` в DBeaver (подключение к Trino: `localhost:8080`, user `guest`, без пароля).
2. Выделить один `INSERT` (от `INSERT INTO` до `WHERE ... IS NULL;`).
3. Нажать `Ctrl+Enter`.
4. В окне параметра ввести дату **в кавычках**, например `'1995-12-19'`.
5. Повторить для всех 20 `INSERT`.

Дата трактуется как день заказа (`orders.orderdate`). `lineitem` и справочники грузятся по участию в заказах этого дня.

Пример даты с заказами в `tiny`: `1995-12-19` (16 заказов).

## Результаты проверки

### Полная загрузка (`tiny`)

| Таблица | Строк |
|---|---|
| `hub_region` | 5 |
| `hub_nation` | 25 |
| `hub_customer` | 1500 |
| `hub_supplier` | 100 |
| `hub_part` | 2000 |
| `hub_orders` | 15000 |
| `link_nation_region` | 25 |
| `link_customer_nation` | 1500 |
| `link_supplier_nation` | 100 |
| `link_orders_customer` | 15000 |
| `link_partsupp` | 8000 |
| `link_lineitem` | 60175 |
| `sat_region` | 5 |
| `sat_nation` | 25 |
| `sat_customer` | 1500 |
| `sat_supplier` | 100 |
| `sat_part` | 2000 |
| `sat_orders` | 15000 |
| `sat_partsupp` | 8000 |
| `sat_lineitem` | 60175 |

Повторный запуск `02_load_full.sql` — 20×`INSERT: 0 rows` (идемпотентность).

### Загрузка за день (`1995-12-19`)

| Таблица | Строк |
|---|---|
| `hub_orders` | 16 |
| `hub_customer` | 16 |
| `hub_part` | 58 |
| `hub_supplier` | 39 |
| `hub_nation` | 21 |
| `hub_region` | 5 |
| `link_orders_customer` | 16 |
| `link_customer_nation` | 16 |
| `link_supplier_nation` | 39 |
| `link_nation_region` | 21 |
| `link_lineitem` | 60 |
| `link_partsupp` | 232 |
| `sat_orders` | 16 |
| `sat_customer` | 16 |
| `sat_part` | 58 |
| `sat_supplier` | 39 |
| `sat_nation` | 21 |
| `sat_region` | 5 |
| `sat_lineitem` | 60 |
| `sat_partsupp` | 232 |

Повторный запуск за ту же дату — счётчики не меняются (идемпотентность).

## Особенности Trino

- **`md5()` принимает только `varbinary`** — поэтому используется `to_hex(md5(to_utf8(cast(... as varchar))))`.
- **Trino не принимает `CONSTRAINT ... PRIMARY KEY`** в `CREATE TABLE` — физические PK не создаются.
- **Trino не поддерживает multi-statement через JDBC** — поэтому `03_load_by_day.sql` выполняется по одному `INSERT` в DBeaver, а `01`/`02` — через Trino CLI, который сам разбивает файл по `;`.
- **TPC-H-коннектор использует `SIMPLIFIED`-имена колонок** — `regionkey`, `nationkey`, `custkey` и т.д. (без префиксов).
- **`numeric` не поддерживается в `CREATE TABLE`** — используется `decimal(15,2)`.