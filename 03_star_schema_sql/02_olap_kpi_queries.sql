-- ============================================================================
-- QUERY VERIFIKASI LOAD & ANALISIS OLAP 5 KPI (MySQL)
-- Mengacu pola OLAP (Roll-up, Slice, Drill-down, Dice, Pivot) pada DWBI W09
-- Jalankan setelah proses ETL Pentaho (Bab IV) & integrasi ML (Bab V) selesai
-- ============================================================================

USE dw_hotel_kpi;

-- ============================================================================
-- 0. VERIFIKASI HASIL LOAD DATA WAREHOUSE (untuk screenshot Subbab 4.3)
-- ============================================================================
SELECT 'dim_waktu'    AS nama_tabel, COUNT(*) AS jumlah_baris FROM dim_waktu
UNION ALL
SELECT 'dim_hotel',   COUNT(*) FROM dim_hotel
UNION ALL
SELECT 'dim_negara',  COUNT(*) FROM dim_negara
UNION ALL
SELECT 'dim_segmen',  COUNT(*) FROM dim_segmen
UNION ALL
SELECT 'dim_kamar',   COUNT(*) FROM dim_kamar
UNION ALL
SELECT 'dim_deposit', COUNT(*) FROM dim_deposit
UNION ALL
SELECT 'fact_booking', COUNT(*) FROM fact_booking;

-- ============================================================================
-- 1. KPI 1 (Room Revenue Growth) & KPI 2 (Weighted ADR Growth)
--    Operasi OLAP: Roll-up per tahun + Slice periode sebanding (Jan-Ags)
-- ============================================================================
SELECT
    ROUND(rev_2016, 2) AS revenue_2016,
    ROUND(rev_2017, 2) AS revenue_2017,
    ROUND(((rev_2017 - rev_2016) / rev_2016) * 100, 2) AS revenue_growth_pct,
    CASE
        WHEN ((rev_2017 - rev_2016) / rev_2016) * 100 >= 20 THEN 'Tercapai (Hijau)'
        WHEN ((rev_2017 - rev_2016) / rev_2016) * 100 >= 16 THEN 'Mendekati (Kuning)'
        ELSE 'Tidak Tercapai (Merah)'
    END AS status_kpi_1,
    ROUND(rev_2016 / nights_2016, 2) AS weighted_adr_2016,
    ROUND(rev_2017 / nights_2017, 2) AS weighted_adr_2017,
    ROUND((((rev_2017 / nights_2017) - (rev_2016 / nights_2016)) / (rev_2016 / nights_2016)) * 100, 2) AS adr_growth_pct,
    CASE
        WHEN ((((rev_2017 / nights_2017) - (rev_2016 / nights_2016)) / (rev_2016 / nights_2016)) * 100) >= 12 THEN 'Tercapai (Hijau)'
        WHEN ((((rev_2017 / nights_2017) - (rev_2016 / nights_2016)) / (rev_2016 / nights_2016)) * 100) >= 9.6 THEN 'Mendekati (Kuning)'
        ELSE 'Tidak Tercapai (Merah)'
    END AS status_kpi_2
FROM (
    SELECT
        SUM(CASE WHEN w.tahun = 2016 THEN f.realized_revenue ELSE 0 END) AS rev_2016,
        SUM(CASE WHEN w.tahun = 2017 THEN f.realized_revenue ELSE 0 END) AS rev_2017,
        SUM(CASE WHEN w.tahun = 2016 THEN f.realized_nights  ELSE 0 END) AS nights_2016,
        SUM(CASE WHEN w.tahun = 2017 THEN f.realized_nights  ELSE 0 END) AS nights_2017
    FROM fact_booking f
    JOIN dim_waktu w ON f.id_waktu = w.id_waktu
    WHERE w.tahun IN (2016, 2017)
      AND w.bulan <= 8
) AS ringkasan_yoy;

-- Slice per bulan & Pivot tahun (Jan-Ags 2016 vs 2017)
SELECT
    w.bulan,
    w.nama_bulan,
    ROUND(SUM(CASE WHEN w.tahun = 2016 THEN f.realized_revenue ELSE 0 END), 2) AS rev_2016,
    ROUND(SUM(CASE WHEN w.tahun = 2017 THEN f.realized_revenue ELSE 0 END), 2) AS rev_2017,
    ROUND(
        (SUM(CASE WHEN w.tahun = 2017 THEN f.realized_revenue ELSE 0 END) -
         SUM(CASE WHEN w.tahun = 2016 THEN f.realized_revenue ELSE 0 END)) /
        NULLIF(SUM(CASE WHEN w.tahun = 2016 THEN f.realized_revenue ELSE 0 END), 0) * 100,
    2) AS growth_pct
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
WHERE w.tahun IN (2016, 2017)
  AND w.bulan <= 8
GROUP BY w.bulan, w.nama_bulan
ORDER BY w.bulan;

-- ============================================================================
-- 2. KPI 3 (Occupancy Rate) — Jan-Ags 2017
--    Operasi OLAP: Roll-up total & Drill-down per Hotel dan Bulan
-- ============================================================================

-- 2a. Total Occupancy Rate (Jan-Ags 2017)
SELECT
    SUM(f.realized_nights) AS total_realized_nights,
    (SELECT SUM(total_rooms) FROM dim_hotel) AS total_rooms,
    (SELECT COUNT(*) FROM dim_waktu WHERE tahun = 2017 AND bulan <= 8) AS jumlah_hari,
    ROUND(
        SUM(f.realized_nights) /
        ((SELECT SUM(total_rooms) FROM dim_hotel) *
         (SELECT COUNT(*) FROM dim_waktu WHERE tahun = 2017 AND bulan <= 8)) * 100,
    2) AS occupancy_rate_pct
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
WHERE w.tahun = 2017
  AND w.bulan <= 8;

-- 2b. Drill-down Occupancy Rate per Hotel (Jan-Ags 2017)
SELECT
    h.hotel_name,
    h.city,
    h.total_rooms,
    SUM(f.realized_nights) AS realized_nights,
    ROUND(
        SUM(f.realized_nights) /
        (h.total_rooms * (SELECT COUNT(*) FROM dim_waktu WHERE tahun = 2017 AND bulan <= 8)) * 100,
    2) AS occupancy_rate_pct
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
JOIN dim_hotel h ON f.id_hotel = h.id_hotel
WHERE w.tahun = 2017
  AND w.bulan <= 8
GROUP BY h.id_hotel, h.hotel_name, h.city, h.total_rooms
ORDER BY occupancy_rate_pct DESC;

-- 2c. Drill-down Occupancy Rate per Bulan (Jan-Ags 2017)
SELECT
    w.bulan,
    w.nama_bulan,
    SUM(f.realized_nights) AS realized_nights,
    hari_bulan.jumlah_hari,
    ROUND(
        SUM(f.realized_nights) /
        ((SELECT SUM(total_rooms) FROM dim_hotel) * hari_bulan.jumlah_hari) * 100,
    2) AS occupancy_rate_pct
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
JOIN (
    SELECT bulan, COUNT(*) AS jumlah_hari
    FROM dim_waktu
    WHERE tahun = 2017 AND bulan <= 8
    GROUP BY bulan
) AS hari_bulan ON w.bulan = hari_bulan.bulan
WHERE w.tahun = 2017
  AND w.bulan <= 8
GROUP BY w.bulan, w.nama_bulan, hari_bulan.jumlah_hari
ORDER BY w.bulan;

-- ============================================================================
-- 3. KPI 4 (Cancellation Rate) — Alur OLAP 5 Langkah (Roll-up -> Slice -> Drill-down -> Dice)
-- ============================================================================

-- Langkah 1 (Roll-up): Cancellation Rate Jan-Ags 2016 vs Jan-Ags 2017
SELECT
    w.tahun,
    COUNT(*) AS total_booking,
    SUM(f.is_canceled) AS total_batal,
    ROUND(SUM(f.is_canceled) / COUNT(*) * 100, 2) AS cancel_rate_pct,
    ROUND(SUM(f.lost_revenue), 2) AS total_lost_revenue
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
WHERE w.tahun IN (2016, 2017)
  AND w.bulan <= 8
GROUP BY w.tahun
ORDER BY w.tahun;

-- Langkah 2 (Slice): Cancellation Rate per Bulan pada Jan-Ags 2017
SELECT
    w.bulan,
    w.nama_bulan,
    COUNT(*) AS total_booking,
    SUM(f.is_canceled) AS total_batal,
    ROUND(SUM(f.is_canceled) / COUNT(*) * 100, 2) AS cancel_rate_pct
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
WHERE w.tahun = 2017
  AND w.bulan <= 8
GROUP BY w.bulan, w.nama_bulan
ORDER BY w.bulan;

-- Langkah 3 (Drill-down 1): Cancellation Rate per Hotel (Jan-Ags 2017)
SELECT
    h.hotel_name,
    COUNT(*) AS total_booking,
    SUM(f.is_canceled) AS total_batal,
    ROUND(SUM(f.is_canceled) / COUNT(*) * 100, 2) AS cancel_rate_pct,
    ROUND(SUM(f.lost_revenue), 2) AS lost_revenue
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
JOIN dim_hotel h ON f.id_hotel = h.id_hotel
WHERE w.tahun = 2017
  AND w.bulan <= 8
GROUP BY h.id_hotel, h.hotel_name
ORDER BY cancel_rate_pct DESC;

-- Langkah 4 (Drill-down 2): Cancellation Rate per Market Segment di City Hotel (Jan-Ags 2017)
SELECT
    s.market_segment,
    COUNT(*) AS total_booking,
    SUM(f.is_canceled) AS total_batal,
    ROUND(SUM(f.is_canceled) / COUNT(*) * 100, 2) AS cancel_rate_pct,
    ROUND(SUM(f.lost_revenue), 2) AS lost_revenue
FROM fact_booking f
JOIN dim_waktu w  ON f.id_waktu  = w.id_waktu
JOIN dim_hotel h  ON f.id_hotel  = h.id_hotel
JOIN dim_segmen s ON f.id_segmen = s.id_segmen
WHERE w.tahun = 2017
  AND w.bulan <= 8
  AND h.hotel_name = 'City Hotel'
GROUP BY s.market_segment
ORDER BY cancel_rate_pct DESC;

-- Langkah 5 (Dice): Kombinasi Hotel x Deposit Type x Lead Time Group (Jan-Ags 2017)
SELECT
    h.hotel_name,
    d.deposit_type,
    f.lead_time_group,
    COUNT(*) AS total_booking,
    ROUND(SUM(f.is_canceled) / COUNT(*) * 100, 2) AS cancel_rate_pct,
    ROUND(SUM(f.lost_revenue), 2) AS lost_revenue
FROM fact_booking f
JOIN dim_waktu w   ON f.id_waktu   = w.id_waktu
JOIN dim_hotel h   ON f.id_hotel   = h.id_hotel
JOIN dim_deposit d ON f.id_deposit = d.id_deposit
WHERE w.tahun = 2017
  AND w.bulan <= 8
GROUP BY h.hotel_name, d.deposit_type, f.lead_time_group
ORDER BY lost_revenue DESC
LIMIT 15;

-- Analisis tambahan data pendukung: Domestik vs Mancanegara & Hari Libur Portugal
SELECT
    CASE WHEN n.is_domestic = 1 THEN 'Domestik (Portugal)' ELSE 'Mancanegara' END AS asal_tamu,
    COUNT(*) AS total_booking,
    ROUND(SUM(f.is_canceled) / COUNT(*) * 100, 2) AS cancel_rate_pct,
    ROUND(SUM(f.realized_revenue), 2) AS realized_revenue
FROM fact_booking f
JOIN dim_waktu w  ON f.id_waktu  = w.id_waktu
JOIN dim_negara n ON f.id_negara = n.id_negara
WHERE w.tahun = 2017
  AND w.bulan <= 8
GROUP BY n.is_domestic;

SELECT
    CASE WHEN w.is_holiday = 1 THEN 'Hari Libur Nasional Portugal' ELSE 'Hari Biasa' END AS jenis_hari,
    COUNT(*) AS total_booking,
    ROUND(SUM(f.realized_revenue) / NULLIF(SUM(f.realized_nights), 0), 2) AS weighted_adr,
    ROUND(SUM(f.is_canceled) / COUNT(*) * 100, 2) AS cancel_rate_pct
FROM fact_booking f
JOIN dim_waktu w ON f.id_waktu = w.id_waktu
WHERE w.tahun = 2017
  AND w.bulan <= 8
GROUP BY w.is_holiday;

-- ============================================================================
-- 4. KPI 5 (Predicted Revenue-at-Risk Ratio) — Leading Indicator dari ML (Bab V)
--    Jalankan setelah kolom predicted_* pada fact_booking diisi dari Colab
-- ============================================================================

-- 4a. Ringkasan KPI 5 (periode uji / seluruh data terprediksi)
SELECT
    COUNT(*) AS total_booking_dinilai,
    SUM(f.predicted_is_canceled) AS total_diprediksi_batal,
    ROUND(SUM(f.potential_revenue), 2) AS total_potential_revenue,
    ROUND(SUM(f.predicted_revenue_at_risk), 2) AS total_revenue_at_risk,
    ROUND(SUM(f.predicted_revenue_at_risk) / NULLIF(SUM(f.potential_revenue), 0) * 100, 2) AS predicted_revenue_at_risk_pct
FROM fact_booking f
WHERE f.predicted_is_canceled IS NOT NULL;

-- 4b. Drill-down KPI 5 per Hotel dan Market Segment
SELECT
    h.hotel_name,
    s.market_segment,
    COUNT(*) AS total_booking,
    SUM(f.predicted_is_canceled) AS diprediksi_batal,
    ROUND(SUM(f.predicted_revenue_at_risk), 2) AS revenue_at_risk,
    ROUND(SUM(f.predicted_revenue_at_risk) / NULLIF(SUM(f.potential_revenue), 0) * 100, 2) AS revenue_at_risk_pct
FROM fact_booking f
JOIN dim_hotel h  ON f.id_hotel  = h.id_hotel
JOIN dim_segmen s ON f.id_segmen = s.id_segmen
WHERE f.predicted_is_canceled IS NOT NULL
GROUP BY h.hotel_name, s.market_segment
ORDER BY revenue_at_risk DESC;
