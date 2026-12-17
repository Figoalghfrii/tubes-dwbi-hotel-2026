-- ============================================================================
-- BAB III: IMPLEMENTASI DDL STAR SCHEMA DATA WAREHOUSE (MySQL)
-- Studi Kasus : Hotel Booking Demand (City Hotel Lisbon & Resort Hotel Algarve)
-- Database    : dw_hotel_kpi
-- Arsitektur  : Star Schema (1 Tabel Fakta + 6 Tabel Dimensi)
-- Kompatibel  : MySQL 5.7 / 8.0+ dan MariaDB (XAMPP)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS dw_hotel_kpi
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE dw_hotel_kpi;

-- Hapus tabel jika sudah ada (urutan: fakta terlebih dahulu agar tidak bentrok FK)
DROP TABLE IF EXISTS fact_booking;
DROP TABLE IF EXISTS dim_deposit;
DROP TABLE IF EXISTS dim_kamar;
DROP TABLE IF EXISTS dim_segmen;
DROP TABLE IF EXISTS dim_negara;
DROP TABLE IF EXISTS dim_hotel;
DROP TABLE IF EXISTS dim_waktu;

-- ============================================================================
-- 1. TABEL DIMENSI WAKTU (dim_waktu)
--    Sumber: Kalender kedatangan (2015-07-01 s.d. 2017-08-31)
--            + Data Pendukung portugal_holidays_2015_2017.csv
-- ============================================================================
CREATE TABLE dim_waktu (
    id_waktu         INT          NOT NULL,         -- Format YYYYMMDD (contoh: 20170831)
    tanggal          DATE         NOT NULL,
    tahun            SMALLINT     NOT NULL,
    kuartal          TINYINT      NOT NULL,
    bulan            TINYINT      NOT NULL,
    nama_bulan       VARCHAR(15)  NOT NULL,
    minggu_ke        TINYINT      NOT NULL,
    hari             TINYINT      NOT NULL,
    nama_hari        VARCHAR(15)  NOT NULL,
    is_weekend       TINYINT(1)   NOT NULL DEFAULT 0,
    is_holiday       TINYINT(1)   NOT NULL DEFAULT 0,
    nama_hari_libur  VARCHAR(100) NULL,
    PRIMARY KEY (id_waktu),
    UNIQUE KEY uq_dim_waktu_tanggal (tanggal),
    INDEX idx_waktu_tahun_bulan (tahun, bulan)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 2. TABEL DIMENSI HOTEL (dim_hotel)
--    Sumber: hotel_bookings.csv + Data Pendukung hotel_metadata.csv
-- ============================================================================
CREATE TABLE dim_hotel (
    id_hotel      INT          NOT NULL AUTO_INCREMENT,
    hotel_name    VARCHAR(50)  NOT NULL,
    city          VARCHAR(50)  NOT NULL,
    country       VARCHAR(50)  NOT NULL,
    total_rooms   INT          NOT NULL,            -- City Hotel: 230, Resort Hotel: 190
    PRIMARY KEY (id_hotel),
    UNIQUE KEY uq_dim_hotel_name (hotel_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 3. TABEL DIMENSI NEGARA (dim_negara)
--    Sumber: hotel_bookings.csv + Data Pendukung country_iso.csv
-- ============================================================================
CREATE TABLE dim_negara (
    id_negara     INT          NOT NULL AUTO_INCREMENT,
    country_code  VARCHAR(10)  NOT NULL,            -- Kode ISO-3 (PRT, GBR, ..., UNK)
    country_name  VARCHAR(100) NOT NULL,
    region        VARCHAR(50)  NOT NULL,            -- Europe, Americas, Asia, Africa, Oceania, Unknown
    is_domestic   TINYINT(1)   NOT NULL DEFAULT 0,  -- 1 = Portugal (PRT), 0 = Mancanegara
    PRIMARY KEY (id_negara),
    UNIQUE KEY uq_dim_negara_code (country_code),
    INDEX idx_negara_region (region)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 4. TABEL DIMENSI SEGMEN PASAR & KANAL DISTRIBUSI (dim_segmen)
--    Sumber: hotel_bookings.csv (market_segment, distribution_channel, customer_type)
-- ============================================================================
CREATE TABLE dim_segmen (
    id_segmen             INT         NOT NULL AUTO_INCREMENT,
    market_segment        VARCHAR(50) NOT NULL,
    distribution_channel  VARCHAR(50) NOT NULL,
    customer_type         VARCHAR(50) NOT NULL,
    PRIMARY KEY (id_segmen),
    UNIQUE KEY uq_dim_segmen (market_segment, distribution_channel, customer_type),
    INDEX idx_segmen_market (market_segment)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 5. TABEL DIMENSI KAMAR & PAKET MAKAN (dim_kamar)
--    Sumber: hotel_bookings.csv (reserved_room_type, meal; 'Undefined' -> 'SC')
-- ============================================================================
CREATE TABLE dim_kamar (
    id_kamar            INT         NOT NULL AUTO_INCREMENT,
    reserved_room_type  VARCHAR(10) NOT NULL,
    meal_code           VARCHAR(15) NOT NULL,
    meal_description    VARCHAR(50) NOT NULL,
    PRIMARY KEY (id_kamar),
    UNIQUE KEY uq_dim_kamar (reserved_room_type, meal_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 6. TABEL DIMENSI TIPE DEPOSIT (dim_deposit)
--    Sumber: hotel_bookings.csv (deposit_type)
-- ============================================================================
CREATE TABLE dim_deposit (
    id_deposit           INT          NOT NULL AUTO_INCREMENT,
    deposit_type         VARCHAR(30)  NOT NULL,
    deposit_description  VARCHAR(100) NULL,
    PRIMARY KEY (id_deposit),
    UNIQUE KEY uq_dim_deposit_type (deposit_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 7. TABEL FAKTA RESERVASI HOTEL (fact_booking)
--    Grain : 1 baris = 1 record reservasi kamar valid (surrogate key id_booking; 119.208 baris bersih)
-- ============================================================================
CREATE TABLE fact_booking (
    id_booking                 INT           NOT NULL AUTO_INCREMENT,
    id_waktu                   INT           NOT NULL,
    id_hotel                   INT           NOT NULL,
    id_negara                  INT           NOT NULL,
    id_segmen                  INT           NOT NULL,
    id_kamar                   INT           NOT NULL,
    id_deposit                 INT           NOT NULL,

    -- Measures Operasional & Finansial (diisi saat proses ETL Bab IV)
    is_canceled                TINYINT(1)    NOT NULL,
    lead_time                  INT           NOT NULL,
    lead_time_group            VARCHAR(20)   NOT NULL,  -- 0-7 hari, 8-30 hari, 31-90 hari, >90 hari
    stays_in_weekend_nights    INT           NOT NULL,
    stays_in_week_nights       INT           NOT NULL,
    total_nights               INT           NOT NULL,
    realized_nights            INT           NOT NULL,  -- total_nights jika is_canceled = 0, selain itu 0
    adults                     INT           NOT NULL,
    children                   INT           NOT NULL,
    babies                     INT           NOT NULL,
    total_guests               INT           NOT NULL,
    adr                        DECIMAL(10,2) NOT NULL,
    potential_revenue          DECIMAL(12,2) NOT NULL,  -- adr * total_nights
    realized_revenue           DECIMAL(12,2) NOT NULL,  -- adr * total_nights jika is_canceled = 0, selain itu 0
    lost_revenue               DECIMAL(12,2) NOT NULL,  -- adr * total_nights jika is_canceled = 1, selain itu 0
    is_repeated_guest          TINYINT(1)    NOT NULL,
    previous_cancellations     INT           NOT NULL,
    booking_changes            INT           NOT NULL,
    total_of_special_requests  INT           NOT NULL,

    -- Measures Prediktif (diisi saat integrasi hasil Data Mining Bab V)
    predicted_is_canceled      TINYINT(1)    NULL,
    cancel_probability         DECIMAL(6,4)  NULL,
    predicted_revenue_at_risk  DECIMAL(12,2) NULL,      -- potential_revenue jika predicted_is_canceled = 1, selain itu 0

    PRIMARY KEY (id_booking),

    -- Foreign Key Constraints
    CONSTRAINT fk_fact_waktu   FOREIGN KEY (id_waktu)   REFERENCES dim_waktu(id_waktu),
    CONSTRAINT fk_fact_hotel   FOREIGN KEY (id_hotel)   REFERENCES dim_hotel(id_hotel),
    CONSTRAINT fk_fact_negara  FOREIGN KEY (id_negara)  REFERENCES dim_negara(id_negara),
    CONSTRAINT fk_fact_segmen  FOREIGN KEY (id_segmen)  REFERENCES dim_segmen(id_segmen),
    CONSTRAINT fk_fact_kamar   FOREIGN KEY (id_kamar)   REFERENCES dim_kamar(id_kamar),
    CONSTRAINT fk_fact_deposit FOREIGN KEY (id_deposit) REFERENCES dim_deposit(id_deposit),

    -- Index untuk mempercepat query OLAP & Dashboard
    INDEX idx_fact_waktu_hotel (id_waktu, id_hotel),
    INDEX idx_fact_negara      (id_negara),
    INDEX idx_fact_segmen      (id_segmen),
    INDEX idx_fact_kamar       (id_kamar),
    INDEX idx_fact_deposit     (id_deposit),
    INDEX idx_fact_lead_group  (lead_time_group),
    INDEX idx_fact_canceled    (is_canceled)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- VERIFIKASI STRUKTUR TABEL (untuk screenshot Subbab 3.3)
-- ============================================================================
SHOW TABLES;
DESCRIBE fact_booking;
