# Diagram Star Schema (`dw_hotel_kpi`)

Gunakan kode Mermaid di bawah ini pada [mermaid.live](https://mermaid.live/) atau draw.io (*Arrange → Insert → Advanced → Mermaid*), atau langsung gunakan fitur **Database → Reverse Engineer** di **MySQL Workbench** setelah menjalankan `01_ddl_star_schema.sql` untuk menghasilkan **Gambar 3.1** pada laporan.

```mermaid
erDiagram
    dim_waktu ||--o{ fact_booking : "id_waktu"
    dim_hotel ||--o{ fact_booking : "id_hotel"
    dim_negara ||--o{ fact_booking : "id_negara"
    dim_segmen ||--o{ fact_booking : "id_segmen"
    dim_kamar ||--o{ fact_booking : "id_kamar"
    dim_deposit ||--o{ fact_booking : "id_deposit"

    dim_waktu {
        INT id_waktu PK
        DATE tanggal
        SMALLINT tahun
        TINYINT kuartal
        TINYINT bulan
        VARCHAR nama_bulan
        TINYINT minggu_ke
        TINYINT hari
        VARCHAR nama_hari
        TINYINT is_weekend
        TINYINT is_holiday
        VARCHAR nama_hari_libur
    }

    dim_hotel {
        INT id_hotel PK
        VARCHAR hotel_name
        VARCHAR city
        VARCHAR country
        INT total_rooms
    }

    dim_negara {
        INT id_negara PK
        VARCHAR country_code
        VARCHAR country_name
        VARCHAR region
        TINYINT is_domestic
    }

    dim_segmen {
        INT id_segmen PK
        VARCHAR market_segment
        VARCHAR distribution_channel
        VARCHAR customer_type
    }

    dim_kamar {
        INT id_kamar PK
        VARCHAR reserved_room_type
        VARCHAR meal_code
        VARCHAR meal_description
    }

    dim_deposit {
        INT id_deposit PK
        VARCHAR deposit_type
        VARCHAR deposit_description
    }

    fact_booking {
        INT id_booking PK
        INT id_waktu FK
        INT id_hotel FK
        INT id_negara FK
        INT id_segmen FK
        INT id_kamar FK
        INT id_deposit FK
        TINYINT is_canceled
        INT lead_time
        VARCHAR lead_time_group
        INT stays_in_weekend_nights
        INT stays_in_week_nights
        INT total_nights
        INT realized_nights
        INT adults
        INT children
        INT babies
        INT total_guests
        DECIMAL adr
        DECIMAL potential_revenue
        DECIMAL realized_revenue
        DECIMAL lost_revenue
        TINYINT is_repeated_guest
        INT previous_cancellations
        INT booking_changes
        INT total_of_special_requests
        TINYINT predicted_is_canceled
        DECIMAL cancel_probability
        DECIMAL predicted_revenue_at_risk
    }
```
