-- ============================================================================
-- BAB V (SUBBAB 5.4): INTEGRASI HASIL PREDIKSI DATA MINING KE DATA WAREHOUSE
-- Database    : dw_hotel_kpi (MySQL 5.7 / 8.0+ / MariaDB XAMPP)
-- Input CSV   : 01_data/processed/prediksi_kpi5_2017.csv (hasil Colab Bab V)
-- Target      : fact_booking (kolom predicted_is_canceled, cancel_probability,
--               predicted_revenue_at_risk) untuk 40.619 baris periode Jan-Ags 2017
-- ============================================================================

USE dw_hotel_kpi;

-- ============================================================================
-- TAHAP 1: BUAT TABEL STAGING SEMENTARA UNTUK IMPORT CSV HASIL COLAB
-- ============================================================================
DROP TABLE IF EXISTS stg_prediksi_kpi5;

CREATE TABLE stg_prediksi_kpi5 (
    id_booking                 INT           NOT NULL,
    predicted_is_canceled      TINYINT(1)    NOT NULL,
    cancel_probability         DECIMAL(6,4)  NOT NULL,
    predicted_revenue_at_risk  DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (id_booking)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- TAHAP 2: IMPORT FILE prediksi_kpi5_2017.csv KE stg_prediksi_kpi5
-- Pilih SALAH SATU cara paling mudah di bawah ini:
--
-- [CARA A - Paling Mudah / Tanpa Masalah Izin File di XAMPP & Workbench]
--   - phpMyAdmin (XAMPP):
--       1. Klik database dw_hotel_kpi -> klik tabel stg_prediksi_kpi5
--       2. Klik tab "Import" -> pilih file prediksi_kpi5_2017.csv
--       3. Format: CSV -> centang "The first line of the file contains the table column names"
--       4. Columns separated with: , -> klik "Import / Go"
--   - MySQL Workbench / DBeaver:
--       Klik kanan tabel stg_prediksi_kpi5 -> Table Data Import Wizard -> pilih prediksi_kpi5_2017.csv
--
-- [CARA B - Cepat via SQL LOAD DATA (jika local_infile aktif di MySQL)]
--   Sesuaikan path file di bawah lalu hapus tanda komentar /* ... */:
-- ============================================================================
/*
LOAD DATA LOCAL INFILE '<path-ke-repo>/01_data/processed/prediksi_kpi5_2017.csv'
INTO TABLE stg_prediksi_kpi5
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id_booking, predicted_is_canceled, cancel_probability, predicted_revenue_at_risk);
*/

-- Cek apakah seluruh 40.619 baris prediksi Jan-Ags 2017 sudah masuk ke staging
SELECT COUNT(*) AS jumlah_baris_staging FROM stg_prediksi_kpi5;

-- ============================================================================
-- TAHAP 3: UPDATE TABEL FAKTA (fact_booking) DARI TABEL STAGING
-- Aman dijalankan berulang kali (idempoten) dan kompatibel dengan Safe Update Mode
-- ============================================================================

-- 3a. Reset kolom prediktif menjadi NULL agar bersih sebelum update ulang
UPDATE fact_booking
SET predicted_is_canceled     = NULL,
    cancel_probability        = NULL,
    predicted_revenue_at_risk = NULL
WHERE id_booking > 0;

-- 3b. Salin hasil prediksi dari stg_prediksi_kpi5 ke fact_booking berdasarkan id_booking
UPDATE fact_booking f
INNER JOIN stg_prediksi_kpi5 s ON f.id_booking = s.id_booking
SET f.predicted_is_canceled     = s.predicted_is_canceled,
    f.cancel_probability        = s.cancel_probability,
    f.predicted_revenue_at_risk = s.predicted_revenue_at_risk
WHERE f.id_booking > 0;

-- ============================================================================
-- TAHAP 4: VERIFIKASI INTEGRASI & PERHITUNGAN KPI 5 (UNTUK GAMBAR 5.2)
-- ============================================================================

-- 4a. Verifikasi sebaran baris terprediksi per tahun
--     (Harus: 2015 = 0 terisi, 2016 = 0 terisi, 2017 = 40.619 terisi)
SELECT
    w.tahun,
    COUNT(*) AS total_baris_fact,
    COUNT(f.predicted_is_canceled) AS baris_terprediksi_ml,
    SUM(CASE WHEN f.predicted_is_canceled = 1 THEN 1 ELSE 0 END) AS diprediksi_batal
FROM fact_booking f
INNER JOIN dim_waktu w ON f.id_waktu = w.id_waktu
GROUP BY w.tahun
ORDER BY w.tahun;

-- 4b. Sampel 10 baris fact_booking setelah integrasi hasil prediksi ML
SELECT
    f.id_booking,
    w.tanggal,
    h.hotel_name,
    s.market_segment,
    d.deposit_type,
    f.is_canceled AS aktual_batal,
    f.predicted_is_canceled,
    f.cancel_probability,
    f.potential_revenue,
    f.predicted_revenue_at_risk
FROM fact_booking f
INNER JOIN dim_waktu   w ON f.id_waktu   = w.id_waktu
INNER JOIN dim_hotel   h ON f.id_hotel   = h.id_hotel
INNER JOIN dim_segmen  s ON f.id_segmen  = s.id_segmen
INNER JOIN dim_deposit d ON f.id_deposit = d.id_deposit
WHERE f.predicted_is_canceled IS NOT NULL
ORDER BY f.id_booking
LIMIT 10;

-- 4c. Ringkasan KPI 5 (Predicted Revenue-at-Risk Ratio — Jan-Ags 2017, Target <= 25%)
--     Hasil angka di sini harus 100% sama dengan output Google Colab Langkah 10!
SELECT
    COUNT(*) AS total_booking_dinilai,
    SUM(f.predicted_is_canceled) AS total_diprediksi_batal,
    ROUND(SUM(f.potential_revenue), 2) AS total_potential_revenue,
    ROUND(SUM(f.predicted_revenue_at_risk), 2) AS total_revenue_at_risk,
    ROUND(SUM(f.predicted_revenue_at_risk) / NULLIF(SUM(f.potential_revenue), 0) * 100, 2) AS predicted_revenue_at_risk_pct,
    CASE
        WHEN (SUM(f.predicted_revenue_at_risk) / NULLIF(SUM(f.potential_revenue), 0) * 100) <= 25 THEN 'Tercapai (Hijau)'
        WHEN (SUM(f.predicted_revenue_at_risk) / NULLIF(SUM(f.potential_revenue), 0) * 100) <= 31.25 THEN 'Mendekati (Kuning)'
        ELSE 'Tidak Tercapai (Merah)'
    END AS status_kpi_5
FROM fact_booking f
WHERE f.predicted_is_canceled IS NOT NULL;

-- 4d. Drill-down KPI 5 per Hotel dan Market Segment (Jan-Ags 2017)
SELECT
    h.hotel_name,
    s.market_segment,
    COUNT(*) AS total_booking,
    SUM(f.predicted_is_canceled) AS diprediksi_batal,
    ROUND(SUM(f.potential_revenue), 2) AS potential_revenue,
    ROUND(SUM(f.predicted_revenue_at_risk), 2) AS revenue_at_risk,
    ROUND(SUM(f.predicted_revenue_at_risk) / NULLIF(SUM(f.potential_revenue), 0) * 100, 2) AS revenue_at_risk_pct
FROM fact_booking f
INNER JOIN dim_hotel  h ON f.id_hotel  = h.id_hotel
INNER JOIN dim_segmen s ON f.id_segmen = s.id_segmen
WHERE f.predicted_is_canceled IS NOT NULL
GROUP BY h.hotel_name, s.market_segment
ORDER BY revenue_at_risk DESC;

-- 4e. Spot-check keselarasan id_booking antara CSV hasil Colab dan tabel fact_booking
--     Memastikan surrogate key AUTO_INCREMENT tidak bergeser setelah Truncate & Reload
SELECT
    MIN(id_booking) AS min_id_booking,
    MAX(id_booking) AS max_id_booking,
    COUNT(*)        AS total_baris_fact
FROM fact_booking;

--     Cek 5 baris pertama 2017 (id_booking 9769 s.d. 9773):
--     - Semua harus bertahun 2017
--     - id_booking 9769: predicted_is_canceled = 1, predicted_revenue_at_risk = 57.60 (= potential_revenue)
--     - id_booking 9773: predicted_is_canceled = 1, predicted_revenue_at_risk = 128.88 (= potential_revenue)
SELECT
    f.id_booking,
    w.tahun,
    w.tanggal,
    h.hotel_name,
    f.potential_revenue,
    f.predicted_is_canceled,
    f.cancel_probability,
    f.predicted_revenue_at_risk
FROM fact_booking f
INNER JOIN dim_waktu w ON f.id_waktu = w.id_waktu
INNER JOIN dim_hotel h ON f.id_hotel = h.id_hotel
WHERE f.id_booking IN (9769, 9770, 9771, 9772, 9773)
ORDER BY f.id_booking;

-- ============================================================================
-- OPSIONAL (BERSIH-BERSIH): Hapus tabel staging setelah verifikasi sukses
-- ============================================================================
-- DROP TABLE IF EXISTS stg_prediksi_kpi5;
