-- Запуск через Trino CLI:
-- Get-Content sql\01_ddl_dds.sql -Raw | docker exec -i trino trino --user guest
--
-- DDS (Data Vault 2.0) для TPC-H
-- Выполняется в Trino, физически таблицы создаются в PostgreSQL (схема dds)


CREATE SCHEMA IF NOT EXISTS postgresql.dds;

-- ХАБЫ (6) 

CREATE TABLE IF NOT EXISTS postgresql.dds.hub_region (
    region_hk      char(32)     NOT NULL,
    r_regionkey    bigint       NOT NULL,
    load_date      timestamp    NOT NULL,
    record_source  varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.hub_nation (
    nation_hk      char(32)     NOT NULL,
    n_nationkey    bigint       NOT NULL,
    load_date      timestamp    NOT NULL,
    record_source  varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.hub_customer (
    customer_hk    char(32)     NOT NULL,
    c_custkey      bigint       NOT NULL,
    load_date      timestamp    NOT NULL,
    record_source  varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.hub_supplier (
    supplier_hk    char(32)     NOT NULL,
    s_suppkey      bigint       NOT NULL,
    load_date      timestamp    NOT NULL,
    record_source  varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.hub_part (
    part_hk        char(32)     NOT NULL,
    p_partkey      bigint       NOT NULL,
    load_date      timestamp    NOT NULL,
    record_source  varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.hub_orders (
    orders_hk      char(32)     NOT NULL,
    o_orderkey     bigint       NOT NULL,
    load_date      timestamp    NOT NULL,
    record_source  varchar(100) NOT NULL
);

-- ЛИНКИ (6)

CREATE TABLE IF NOT EXISTS postgresql.dds.link_nation_region (
    link_nation_region_hk char(32)     NOT NULL,
    nation_hk             char(32)     NOT NULL,
    region_hk             char(32)     NOT NULL,
    load_date             timestamp    NOT NULL,
    record_source         varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.link_customer_nation (
    link_customer_nation_hk char(32)     NOT NULL,
    customer_hk             char(32)     NOT NULL,
    nation_hk               char(32)     NOT NULL,
    load_date               timestamp    NOT NULL,
    record_source           varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.link_supplier_nation (
    link_supplier_nation_hk char(32)     NOT NULL,
    supplier_hk             char(32)     NOT NULL,
    nation_hk               char(32)     NOT NULL,
    load_date               timestamp    NOT NULL,
    record_source           varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.link_orders_customer (
    link_orders_customer_hk char(32)     NOT NULL,
    orders_hk               char(32)     NOT NULL,
    customer_hk             char(32)     NOT NULL,
    load_date               timestamp    NOT NULL,
    record_source           varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.link_partsupp (
    link_partsupp_hk char(32)     NOT NULL,
    part_hk          char(32)     NOT NULL,
    supplier_hk      char(32)     NOT NULL,
    load_date        timestamp    NOT NULL,
    record_source    varchar(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS postgresql.dds.link_lineitem (
    link_lineitem_hk char(32)     NOT NULL,
    orders_hk        char(32)     NOT NULL,
    part_hk          char(32)     NOT NULL,
    supplier_hk      char(32)     NOT NULL,
    l_linenumber     integer      NOT NULL,
    load_date        timestamp    NOT NULL,
    record_source    varchar(100) NOT NULL
);

-- САТЕЛЛИТЫ (8)

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_region (
    region_hk      char(32)     NOT NULL,
    load_date      timestamp    NOT NULL,
    hashdiff       char(32)     NOT NULL,
    record_source  varchar(100) NOT NULL,
    r_name         varchar(50),
    r_comment      varchar(200)
);

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_nation (
    nation_hk      char(32)     NOT NULL,
    load_date      timestamp    NOT NULL,
    hashdiff       char(32)     NOT NULL,
    record_source  varchar(100) NOT NULL,
    n_name         varchar(50),
    n_comment      varchar(200)
);

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_customer (
    customer_hk    char(32)     NOT NULL,
    load_date      timestamp    NOT NULL,
    hashdiff       char(32)     NOT NULL,
    record_source  varchar(100) NOT NULL,
    c_name         varchar(50),
    c_address      varchar(200),
    c_phone        varchar(30),
    c_acctbal      decimal(15,2),
    c_mktsegment   varchar(30),
    c_comment      varchar(200)
);

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_supplier (
    supplier_hk    char(32)     NOT NULL,
    load_date      timestamp    NOT NULL,
    hashdiff       char(32)     NOT NULL,
    record_source  varchar(100) NOT NULL,
    s_name         varchar(50),
    s_address      varchar(200),
    s_phone        varchar(30),
    s_acctbal      decimal(15,2),
    s_comment      varchar(200)
);

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_part (
    part_hk        char(32)     NOT NULL,
    load_date      timestamp    NOT NULL,
    hashdiff       char(32)     NOT NULL,
    record_source  varchar(100) NOT NULL,
    p_name         varchar(100),
    p_mfgr         varchar(50),
    p_brand        varchar(50),
    p_type         varchar(50),
    p_size         integer,
    p_container    varchar(30),
    p_retailprice  decimal(15,2),
    p_comment      varchar(100)
);

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_orders (
    orders_hk      char(32)     NOT NULL,
    load_date      timestamp    NOT NULL,
    hashdiff       char(32)     NOT NULL,
    record_source  varchar(100) NOT NULL,
    o_orderstatus  varchar(5),
    o_totalprice   decimal(15,2),
    o_orderdate    date,
    o_orderpriority varchar(30),
    o_clerk        varchar(30),
    o_shippriority integer,
    o_comment      varchar(100)
);

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_partsupp (
    link_partsupp_hk char(32)     NOT NULL,
    load_date        timestamp    NOT NULL,
    hashdiff         char(32)     NOT NULL,
    record_source    varchar(100) NOT NULL,
    ps_availqty      integer,
    ps_supplycost    decimal(15,2),
    ps_comment       varchar(200)
);

CREATE TABLE IF NOT EXISTS postgresql.dds.sat_lineitem (
    link_lineitem_hk char(32)     NOT NULL,
    load_date        timestamp    NOT NULL,
    hashdiff         char(32)     NOT NULL,
    record_source    varchar(100) NOT NULL,
    l_quantity       decimal(15,2),
    l_extendedprice  decimal(15,2),
    l_discount       decimal(15,2),
    l_tax            decimal(15,2),
    l_returnflag     varchar(5),
    l_linestatus     varchar(5),
    l_shipdate       date,
    l_commitdate     date,
    l_receiptdate    date,
    l_shipinstruct   varchar(50),
    l_shipmode       varchar(20),
    l_comment        varchar(100)
);