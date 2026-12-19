-- Запуск через DBeaver (не через CLI: параметр :load_date — синтаксис DBeaver)
-- ВАЖНО: Trino не поддерживает multi-statement
-- Выполняйте каждый INSERT отдельно: выделить оператор -> Ctrl+Enter
-- Параметр :load_date вводить в кавычках, например '1995-12-19'
--
-- Загрузка TPC-H (tiny) в DDS за один день (параметр CAST(:load_date AS DATE))
-- День = дата заказа (orders.orderdate)
-- Выполняется в DBeaver: при запуске появится окно ввода CAST(:load_date AS DATE)
-- Идемпотентно
--  ХАБЫ
INSERT INTO postgresql.dds.hub_orders
SELECT s.orders_hk, s.orderkey, current_timestamp, 'tpch.tiny.orders'
FROM (
    SELECT to_hex(md5(to_utf8(cast(orderkey as varchar)))) AS orders_hk,
           orderkey
    FROM tpch.tiny.orders
    WHERE orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.hub_orders h ON h.orders_hk = s.orders_hk
WHERE h.orders_hk IS NULL;

INSERT INTO postgresql.dds.hub_customer
SELECT s.customer_hk, s.custkey, current_timestamp, 'tpch.tiny.customer'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(c.custkey as varchar)))) AS customer_hk,
           c.custkey
    FROM tpch.tiny.customer c
    JOIN tpch.tiny.orders o ON o.custkey = c.custkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.hub_customer h ON h.customer_hk = s.customer_hk
WHERE h.customer_hk IS NULL;

INSERT INTO postgresql.dds.hub_part
SELECT s.part_hk, s.partkey, current_timestamp, 'tpch.tiny.part'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(p.partkey as varchar)))) AS part_hk,
           p.partkey
    FROM tpch.tiny.part p
    JOIN tpch.tiny.lineitem l ON l.partkey = p.partkey
    JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.hub_part h ON h.part_hk = s.part_hk
WHERE h.part_hk IS NULL;

INSERT INTO postgresql.dds.hub_supplier
SELECT s.supplier_hk, s.suppkey, current_timestamp, 'tpch.tiny.supplier'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(sp.suppkey as varchar)))) AS supplier_hk,
           sp.suppkey
    FROM tpch.tiny.supplier sp
    JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
    JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.hub_supplier h ON h.supplier_hk = s.supplier_hk
WHERE h.supplier_hk IS NULL;

INSERT INTO postgresql.dds.hub_nation
SELECT s.nation_hk, s.nationkey, current_timestamp, 'tpch.tiny.nation'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(n.nationkey as varchar)))) AS nation_hk,
           n.nationkey
    FROM tpch.tiny.nation n
    WHERE n.nationkey IN (
        SELECT c.nationkey FROM tpch.tiny.customer c
        JOIN tpch.tiny.orders o ON o.custkey = c.custkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
        UNION
        SELECT sp.nationkey FROM tpch.tiny.supplier sp
        JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
        JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
    )
) s
LEFT JOIN postgresql.dds.hub_nation h ON h.nation_hk = s.nation_hk
WHERE h.nation_hk IS NULL;

INSERT INTO postgresql.dds.hub_region
SELECT s.region_hk, s.regionkey, current_timestamp, 'tpch.tiny.region'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(r.regionkey as varchar)))) AS region_hk,
           r.regionkey
    FROM tpch.tiny.region r
    WHERE r.regionkey IN (
        SELECT n.regionkey FROM tpch.tiny.nation n
        WHERE n.nationkey IN (
            SELECT c.nationkey FROM tpch.tiny.customer c
            JOIN tpch.tiny.orders o ON o.custkey = c.custkey
            WHERE o.orderdate = CAST(:load_date AS DATE)
            UNION
            SELECT sp.nationkey FROM tpch.tiny.supplier sp
            JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
            JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
            WHERE o.orderdate = CAST(:load_date AS DATE)
        )
    )
) s
LEFT JOIN postgresql.dds.hub_region h ON h.region_hk = s.region_hk
WHERE h.region_hk IS NULL;

-- ЛИНКИ
INSERT INTO postgresql.dds.link_orders_customer
SELECT s.link_orders_customer_hk, s.orders_hk, s.customer_hk, current_timestamp, 'tpch.tiny.orders'
FROM (
    SELECT to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(orderkey as varchar)))),
               to_hex(md5(to_utf8(cast(custkey as varchar)))))))) AS link_orders_customer_hk,
           to_hex(md5(to_utf8(cast(orderkey as varchar)))) AS orders_hk,
           to_hex(md5(to_utf8(cast(custkey as varchar)))) AS customer_hk
    FROM tpch.tiny.orders
    WHERE orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.link_orders_customer l ON l.link_orders_customer_hk = s.link_orders_customer_hk
WHERE l.link_orders_customer_hk IS NULL;

INSERT INTO postgresql.dds.link_customer_nation
SELECT s.link_customer_nation_hk, s.customer_hk, s.nation_hk, current_timestamp, 'tpch.tiny.customer'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(c.custkey as varchar)))),
               to_hex(md5(to_utf8(cast(c.nationkey as varchar)))))))) AS link_customer_nation_hk,
           to_hex(md5(to_utf8(cast(c.custkey as varchar)))) AS customer_hk,
           to_hex(md5(to_utf8(cast(c.nationkey as varchar)))) AS nation_hk
    FROM tpch.tiny.customer c
    JOIN tpch.tiny.orders o ON o.custkey = c.custkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.link_customer_nation l ON l.link_customer_nation_hk = s.link_customer_nation_hk
WHERE l.link_customer_nation_hk IS NULL;

INSERT INTO postgresql.dds.link_supplier_nation
SELECT s.link_supplier_nation_hk, s.supplier_hk, s.nation_hk, current_timestamp, 'tpch.tiny.supplier'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(sp.suppkey as varchar)))),
               to_hex(md5(to_utf8(cast(sp.nationkey as varchar)))))))) AS link_supplier_nation_hk,
           to_hex(md5(to_utf8(cast(sp.suppkey as varchar)))) AS supplier_hk,
           to_hex(md5(to_utf8(cast(sp.nationkey as varchar)))) AS nation_hk
    FROM tpch.tiny.supplier sp
    JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
    JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.link_supplier_nation l ON l.link_supplier_nation_hk = s.link_supplier_nation_hk
WHERE l.link_supplier_nation_hk IS NULL;

INSERT INTO postgresql.dds.link_nation_region
SELECT s.link_nation_region_hk, s.nation_hk, s.region_hk, current_timestamp, 'tpch.tiny.nation'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(n.nationkey as varchar)))),
               to_hex(md5(to_utf8(cast(n.regionkey as varchar)))))))) AS link_nation_region_hk,
           to_hex(md5(to_utf8(cast(n.nationkey as varchar)))) AS nation_hk,
           to_hex(md5(to_utf8(cast(n.regionkey as varchar)))) AS region_hk
    FROM tpch.tiny.nation n
    WHERE n.nationkey IN (
        SELECT c.nationkey FROM tpch.tiny.customer c
        JOIN tpch.tiny.orders o ON o.custkey = c.custkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
        UNION
        SELECT sp.nationkey FROM tpch.tiny.supplier sp
        JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
        JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
    )
) s
LEFT JOIN postgresql.dds.link_nation_region l ON l.link_nation_region_hk = s.link_nation_region_hk
WHERE l.link_nation_region_hk IS NULL;

INSERT INTO postgresql.dds.link_lineitem
SELECT s.link_lineitem_hk, s.orders_hk, s.part_hk, s.supplier_hk,
       s.linenumber, current_timestamp, 'tpch.tiny.lineitem'
FROM (
    SELECT to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(l.orderkey as varchar)))),
               to_hex(md5(to_utf8(cast(l.partkey as varchar)))),
               to_hex(md5(to_utf8(cast(l.suppkey as varchar)))),
               cast(l.linenumber as varchar))))) AS link_lineitem_hk,
           to_hex(md5(to_utf8(cast(l.orderkey as varchar)))) AS orders_hk,
           to_hex(md5(to_utf8(cast(l.partkey as varchar)))) AS part_hk,
           to_hex(md5(to_utf8(cast(l.suppkey as varchar)))) AS supplier_hk,
           l.linenumber
    FROM tpch.tiny.lineitem l
    JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.link_lineitem lk ON lk.link_lineitem_hk = s.link_lineitem_hk
WHERE lk.link_lineitem_hk IS NULL;

INSERT INTO postgresql.dds.link_partsupp
SELECT s.link_partsupp_hk, s.part_hk, s.supplier_hk, current_timestamp, 'tpch.tiny.partsupp'
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(ps.partkey as varchar)))),
               to_hex(md5(to_utf8(cast(ps.suppkey as varchar)))))))) AS link_partsupp_hk,
           to_hex(md5(to_utf8(cast(ps.partkey as varchar)))) AS part_hk,
           to_hex(md5(to_utf8(cast(ps.suppkey as varchar)))) AS supplier_hk
    FROM tpch.tiny.partsupp ps
    WHERE ps.partkey IN (
        SELECT l.partkey FROM tpch.tiny.lineitem l
        JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
    )
) s
LEFT JOIN postgresql.dds.link_partsupp l ON l.link_partsupp_hk = s.link_partsupp_hk
WHERE l.link_partsupp_hk IS NULL;

--САТЕЛЛИТЫ 
INSERT INTO postgresql.dds.sat_orders
SELECT s.orders_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.orderstatus,''), coalesce(cast(s.totalprice as varchar),''),
           coalesce(cast(s.orderdate as varchar),''), coalesce(s.orderpriority,''),
           coalesce(s.clerk,''), coalesce(cast(s.shippriority as varchar),''),
           coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.orders',
       s.orderstatus, s.totalprice, s.orderdate, s.orderpriority,
       s.clerk, s.shippriority, s.comment
FROM (
    SELECT to_hex(md5(to_utf8(cast(orderkey as varchar)))) AS orders_hk,
           orderstatus, totalprice, orderdate, orderpriority,
           clerk, shippriority, comment
    FROM tpch.tiny.orders
    WHERE orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.sat_orders st
       ON st.orders_hk = s.orders_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.orderstatus,''), coalesce(cast(s.totalprice as varchar),''),
           coalesce(cast(s.orderdate as varchar),''), coalesce(s.orderpriority,''),
           coalesce(s.clerk,''), coalesce(cast(s.shippriority as varchar),''),
           coalesce(s.comment,'')))))
WHERE st.orders_hk IS NULL;

INSERT INTO postgresql.dds.sat_customer
SELECT s.customer_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.name,''), coalesce(s.address,''), coalesce(s.phone,''),
           coalesce(cast(s.acctbal as varchar),''), coalesce(s.mktsegment,''),
           coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.customer',
       s.name, s.address, s.phone, s.acctbal, s.mktsegment, s.comment
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(c.custkey as varchar)))) AS customer_hk,
           c.name, c.address, c.phone, c.acctbal, c.mktsegment, c.comment
    FROM tpch.tiny.customer c
    JOIN tpch.tiny.orders o ON o.custkey = c.custkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.sat_customer st
       ON st.customer_hk = s.customer_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.name,''), coalesce(s.address,''), coalesce(s.phone,''),
           coalesce(cast(s.acctbal as varchar),''), coalesce(s.mktsegment,''),
           coalesce(s.comment,'')))))
WHERE st.customer_hk IS NULL;

INSERT INTO postgresql.dds.sat_supplier
SELECT s.supplier_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.name,''), coalesce(s.address,''), coalesce(s.phone,''),
           coalesce(cast(s.acctbal as varchar),''), coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.supplier',
       s.name, s.address, s.phone, s.acctbal, s.comment
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(sp.suppkey as varchar)))) AS supplier_hk,
           sp.name, sp.address, sp.phone, sp.acctbal, sp.comment
    FROM tpch.tiny.supplier sp
    JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
    JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.sat_supplier st
       ON st.supplier_hk = s.supplier_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.name,''), coalesce(s.address,''), coalesce(s.phone,''),
           coalesce(cast(s.acctbal as varchar),''), coalesce(s.comment,'')))))
WHERE st.supplier_hk IS NULL;

INSERT INTO postgresql.dds.sat_part
SELECT s.part_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.name,''), coalesce(s.mfgr,''), coalesce(s.brand,''),
           coalesce(s.type,''), coalesce(cast(s.size as varchar),''),
           coalesce(s.container,''), coalesce(cast(s.retailprice as varchar),''),
           coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.part',
       s.name, s.mfgr, s.brand, s.type, s.size, s.container,
       s.retailprice, s.comment
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(p.partkey as varchar)))) AS part_hk,
           p.name, p.mfgr, p.brand, p.type, p.size, p.container,
           p.retailprice, p.comment
    FROM tpch.tiny.part p
    JOIN tpch.tiny.lineitem l ON l.partkey = p.partkey
    JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.sat_part st
       ON st.part_hk = s.part_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|',
           coalesce(s.name,''), coalesce(s.mfgr,''), coalesce(s.brand,''),
           coalesce(s.type,''), coalesce(cast(s.size as varchar),''),
           coalesce(s.container,''), coalesce(cast(s.retailprice as varchar),''),
           coalesce(s.comment,'')))))
WHERE st.part_hk IS NULL;

INSERT INTO postgresql.dds.sat_nation
SELECT s.nation_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|', coalesce(s.name,''), coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.nation', s.name, s.comment
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(n.nationkey as varchar)))) AS nation_hk,
           n.name, n.comment
    FROM tpch.tiny.nation n
    WHERE n.nationkey IN (
        SELECT c.nationkey FROM tpch.tiny.customer c
        JOIN tpch.tiny.orders o ON o.custkey = c.custkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
        UNION
        SELECT sp.nationkey FROM tpch.tiny.supplier sp
        JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
        JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
    )
) s
LEFT JOIN postgresql.dds.sat_nation st
       ON st.nation_hk = s.nation_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|', coalesce(s.name,''), coalesce(s.comment,'')))))
WHERE st.nation_hk IS NULL;

INSERT INTO postgresql.dds.sat_region
SELECT s.region_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|', coalesce(s.name,''), coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.region', s.name, s.comment
FROM (
    SELECT DISTINCT
           to_hex(md5(to_utf8(cast(r.regionkey as varchar)))) AS region_hk,
           r.name, r.comment
    FROM tpch.tiny.region r
    WHERE r.regionkey IN (
        SELECT n.regionkey FROM tpch.tiny.nation n
        WHERE n.nationkey IN (
            SELECT c.nationkey FROM tpch.tiny.customer c
            JOIN tpch.tiny.orders o ON o.custkey = c.custkey
            WHERE o.orderdate = CAST(:load_date AS DATE)
            UNION
            SELECT sp.nationkey FROM tpch.tiny.supplier sp
            JOIN tpch.tiny.lineitem l ON l.suppkey = sp.suppkey
            JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
            WHERE o.orderdate = CAST(:load_date AS DATE)
        )
    )
) s
LEFT JOIN postgresql.dds.sat_region st
       ON st.region_hk = s.region_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|', coalesce(s.name,''), coalesce(s.comment,'')))))
WHERE st.region_hk IS NULL;

INSERT INTO postgresql.dds.sat_lineitem
SELECT s.link_lineitem_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|',
           coalesce(cast(s.quantity as varchar),''),
           coalesce(cast(s.extendedprice as varchar),''),
           coalesce(cast(s.discount as varchar),''),
           coalesce(cast(s.tax as varchar),''),
           coalesce(s.returnflag,''), coalesce(s.linestatus,''),
           coalesce(cast(s.shipdate as varchar),''),
           coalesce(cast(s.commitdate as varchar),''),
           coalesce(cast(s.receiptdate as varchar),''),
           coalesce(s.shipinstruct,''), coalesce(s.shipmode,''),
           coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.lineitem',
       s.quantity, s.extendedprice, s.discount, s.tax,
       s.returnflag, s.linestatus, s.shipdate, s.commitdate, s.receiptdate,
       s.shipinstruct, s.shipmode, s.comment
FROM (
    SELECT to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(l.orderkey as varchar)))),
               to_hex(md5(to_utf8(cast(l.partkey as varchar)))),
               to_hex(md5(to_utf8(cast(l.suppkey as varchar)))),
               cast(l.linenumber as varchar))))) AS link_lineitem_hk,
           l.quantity, l.extendedprice, l.discount, l.tax,
           l.returnflag, l.linestatus, l.shipdate, l.commitdate, l.receiptdate,
           l.shipinstruct, l.shipmode, l.comment
    FROM tpch.tiny.lineitem l
    JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
    WHERE o.orderdate = CAST(:load_date AS DATE)
) s
LEFT JOIN postgresql.dds.sat_lineitem st
       ON st.link_lineitem_hk = s.link_lineitem_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|',
           coalesce(cast(s.quantity as varchar),''),
           coalesce(cast(s.extendedprice as varchar),''),
           coalesce(cast(s.discount as varchar),''),
           coalesce(cast(s.tax as varchar),''),
           coalesce(s.returnflag,''), coalesce(s.linestatus,''),
           coalesce(cast(s.shipdate as varchar),''),
           coalesce(cast(s.commitdate as varchar),''),
           coalesce(cast(s.receiptdate as varchar),''),
           coalesce(s.shipinstruct,''), coalesce(s.shipmode,''),
           coalesce(s.comment,'')))))
WHERE st.link_lineitem_hk IS NULL;

INSERT INTO postgresql.dds.sat_partsupp
SELECT s.link_partsupp_hk, current_timestamp,
       to_hex(md5(to_utf8(concat_ws('|',
           coalesce(cast(s.availqty as varchar),''),
           coalesce(cast(s.supplycost as varchar),''),
           coalesce(s.comment,''))))) AS hashdiff,
       'tpch.tiny.partsupp',
       s.availqty, s.supplycost, s.comment
FROM (
    SELECT to_hex(md5(to_utf8(concat_ws('|',
               to_hex(md5(to_utf8(cast(ps.partkey as varchar)))),
               to_hex(md5(to_utf8(cast(ps.suppkey as varchar)))))))) AS link_partsupp_hk,
           ps.availqty, ps.supplycost, ps.comment
    FROM tpch.tiny.partsupp ps
    WHERE ps.partkey IN (
        SELECT l.partkey FROM tpch.tiny.lineitem l
        JOIN tpch.tiny.orders o ON o.orderkey = l.orderkey
        WHERE o.orderdate = CAST(:load_date AS DATE)
    )
) s
LEFT JOIN postgresql.dds.sat_partsupp st
       ON st.link_partsupp_hk = s.link_partsupp_hk
      AND st.hashdiff = to_hex(md5(to_utf8(concat_ws('|',
           coalesce(cast(s.availqty as varchar),''),
           coalesce(cast(s.supplycost as varchar),''),
           coalesce(s.comment,'')))))
WHERE st.link_partsupp_hk IS NULL;