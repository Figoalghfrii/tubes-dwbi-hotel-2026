-- ============================================================================
-- BAB V (SUBBAB 5.4): VERIFIKASI INTEGRASI PREDIKSI DATA MINING KE DATA WAREHOUSE
-- Database    : dw_hotel_kpi (Aiven Cloud MySQL / MySQL 8.0+)
-- Pipeline    : Otomatis dijalankan oleh Master Job Pentaho
--               04_etl_pentaho/00_job_master_etl_dw_hotel.kjb
--               (09_tr_load_ml_prediction.ktr -> stg_prediksi_kpi5 -> UPDATE fact_booking)
-- Tujuan      : Query verifikasi hasil integrasi 40.619 baris prediksi Jan-Ags 2017
--               dan perhitungan KPI 5 (bahan screenshot Subbab 5.4 / Gambar 5.2)
-- ============================================================================

USE dw_hotel_kpi;

-- ============================================================================
-- 1. VERIFIKASI JUMLAH BARIS STAGING & RENTANG SURROGATE KEY fact_booking
--    Target: stg_prediksi_kpi5 = 40.619 baris | fact_booking = 1..119.208
-- ============================================================================
SELECT COUNT(*) AS jumlah_baris_staging FROM stg_prediksi_kpi5;

SELECT
    MIN(id_booking) AS min_id_booking,
    MAX(id_booking) AS max_id_booking,
    COUNT(*)        AS total_baris_fact
FROM fact_booking;

-- ============================================================================
-- 2. VERIFIKASI SEBARAN BARIS TERPREDIKSI PER TAHUN
--    Target: 2015 = 0 terisi, 2016 = 0 terisi, 2017 = 40.619 terisi (12.358 batal)
-- ============================================================================
SELECT
    w.tahun,
    COUNT(*) AS total_baris_fact,
    COUNT(f.predicted_is_canceled) AS baris_terprediksi_ml,
    SUM(CASE WHEN f.predicted_is_canceled = 1 THEN 1 ELSE 0 END) AS diprediksi_batal
FROM fact_booking f
INNER JOIN dim_waktu w ON f.id_waktu = w.id_waktu
GROUP BY w.tahun
ORDER BY w.tahun;

-- ============================================================================
-- 3. SPOT-CHECK KESELARASAN id_booking ANTARA CSV COLAB DAN fact_booking
--    Cek 5 baris awal data 2017 (id_booking 9769 s.d. 9773):
--    - Semua harus bertahun 2017
--    - 9769: predicted_is_canceled = 1, predicted_revenue_at_risk = 57.60 (= potential_revenue)
--    - 9773: predicted_is_canceled = 1, predicted_revenue_at_risk = 128.88 (= potential_revenue)
-- ============================================================================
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
-- 4. SAMPEL 10 BARIS fact_booking SETELAH INTEGRASI PREDIKSI ML
-- ============================================================================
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

-- ============================================================================
-- 5. RINGKASAN KPI 5 (Predicted Revenue-at-Risk Ratio — Jan-Ags 2017, Target <= 25%)
--    Target: 30,94% (EUR 5.270.299,69 / EUR 17.032.309,54) -> Mendekati (Kuning)
-- ============================================================================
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

-- ============================================================================
-- 6. DRILL-DOWN KPI 5 PER HOTEL DAN MARKET SEGMENT (Jan-Ags 2017)
-- ============================================================================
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

-- ============================================================================
-- OPSIONAL: Hapus tabel staging hanya jika ingin membersihkan DB sebelum export akhir
-- (Master Job Pentaho akan membuat/mengosongkan ulang stg_prediksi_kpi5 otomatis)
-- ============================================================================
-- DROP TABLE IF EXISTS stg_prediksi_kpi5;
