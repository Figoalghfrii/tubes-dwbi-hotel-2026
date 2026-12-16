-- ============================================================================
-- QUERY JOIN ANTAR TABEL STAR SCHEMA (MySQL - dw_hotel_kpi)
-- Menggabungkan fact_booking dengan 6 tabel dimensi (tanpa agregasi/perhitungan KPI)
-- Siap dipakai untuk:
--   1. Verifikasi integrasi relasi 7 tabel di MySQL
--   2. Sumber data gabungan (Custom Query / View) untuk Looker Studio
--   3. Referensi kunci JOIN saat manual Blend Data di Looker Studio
-- ============================================================================

USE dw_hotel_kpi;

-- ============================================================================
-- 1. QUERY JOIN LENGKAP 7 TABEL (fact_booking + 6 tabel dimensi)
-- ============================================================================
SELECT
    -- Primary Key & Foreign Keys
    f.id_booking,
    f.id_waktu,
    f.id_hotel,
    f.id_negara,
    f.id_segmen,
    f.id_kamar,
    f.id_deposit,

    -- Atribut dim_waktu
    w.tanggal,
    w.tahun,
    w.kuartal,
    w.bulan,
    w.nama_bulan,
    w.minggu_ke,
    w.hari,
    w.nama_hari,
    w.is_weekend,
    w.is_holiday,
    w.nama_hari_libur,

    -- Atribut dim_hotel
    h.hotel_name,
    h.city              AS hotel_city,
    h.country           AS hotel_country,
    h.total_rooms,

    -- Atribut dim_negara
    n.country_code,
    n.country_name,
    n.region,
    n.is_domestic,

    -- Atribut dim_segmen
    s.market_segment,
    s.distribution_channel,
    s.customer_type,

    -- Atribut dim_kamar
    k.reserved_room_type,
    k.meal_code,
    k.meal_description,

    -- Atribut dim_deposit
    d.deposit_type,
    d.deposit_description,

    -- Measures Operasional & Finansial (fact_booking)
    f.is_canceled,
    f.lead_time,
    f.lead_time_group,
    f.stays_in_weekend_nights,
    f.stays_in_week_nights,
    f.total_nights,
    f.realized_nights,
    f.adults,
    f.children,
    f.babies,
    f.total_guests,
    f.adr,
    f.potential_revenue,
    f.realized_revenue,
    f.lost_revenue,
    f.is_repeated_guest,
    f.previous_cancellations,
    f.booking_changes,
    f.total_of_special_requests,

    -- Measures Prediktif ML (diisi pada Bab V)
    f.predicted_is_canceled,
    f.cancel_probability,
    f.predicted_revenue_at_risk
FROM fact_booking f
INNER JOIN dim_waktu   w ON f.id_waktu   = w.id_waktu
INNER JOIN dim_hotel   h ON f.id_hotel   = h.id_hotel
INNER JOIN dim_negara  n ON f.id_negara  = n.id_negara
INNER JOIN dim_segmen  s ON f.id_segmen  = s.id_segmen
INNER JOIN dim_kamar   k ON f.id_kamar   = k.id_kamar
INNER JOIN dim_deposit d ON f.id_deposit = d.id_deposit;

-- ============================================================================
-- 2. OPSIONAL: SIMPAN SEBAGAI VIEW DI MYSQL (agar tinggal SELECT * FROM vw_hotel_booking_full)
-- ============================================================================
CREATE OR REPLACE VIEW vw_hotel_booking_full AS
SELECT
    f.id_booking,
    f.id_waktu,
    w.tanggal,
    w.tahun,
    w.kuartal,
    w.bulan,
    w.nama_bulan,
    w.minggu_ke,
    w.hari,
    w.nama_hari,
    w.is_weekend,
    w.is_holiday,
    w.nama_hari_libur,
    h.hotel_name,
    h.city              AS hotel_city,
    h.country           AS hotel_country,
    h.total_rooms,
    n.country_code,
    n.country_name,
    n.region,
    n.is_domestic,
    s.market_segment,
    s.distribution_channel,
    s.customer_type,
    k.reserved_room_type,
    k.meal_code,
    k.meal_description,
    d.deposit_type,
    d.deposit_description,
    f.is_canceled,
    f.lead_time,
    f.lead_time_group,
    f.stays_in_weekend_nights,
    f.stays_in_week_nights,
    f.total_nights,
    f.realized_nights,
    f.adults,
    f.children,
    f.babies,
    f.total_guests,
    f.adr,
    f.potential_revenue,
    f.realized_revenue,
    f.lost_revenue,
    f.is_repeated_guest,
    f.previous_cancellations,
    f.booking_changes,
    f.total_of_special_requests,
    f.predicted_is_canceled,
    f.cancel_probability,
    f.predicted_revenue_at_risk
FROM fact_booking f
INNER JOIN dim_waktu   w ON f.id_waktu   = w.id_waktu
INNER JOIN dim_hotel   h ON f.id_hotel   = h.id_hotel
INNER JOIN dim_negara  n ON f.id_negara  = n.id_negara
INNER JOIN dim_segmen  s ON f.id_segmen  = s.id_segmen
INNER JOIN dim_kamar   k ON f.id_kamar   = k.id_kamar
INNER JOIN dim_deposit d ON f.id_deposit = d.id_deposit;

-- Cek 10 baris pertama hasil JOIN (cepat & ringan untuk screenshot)
SELECT * FROM vw_hotel_booking_full LIMIT 10;
