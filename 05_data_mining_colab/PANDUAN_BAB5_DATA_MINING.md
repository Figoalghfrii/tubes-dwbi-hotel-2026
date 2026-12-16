# Panduan Eksekusi Bab V — Implementasi Data Mining (KPI 5)

Panduan singkat menjalankan notebook pemodelan klasifikasi pembatalan reservasi (sesuai **Modul 1, 2, dan 3 Praktikum Data Mining DASPRO**) serta mengintegrasikan hasil prediksinya ke MySQL Data Warehouse `dw_hotel_kpi`.

---

## 1. Menjalankan Notebook di Google Colab

1. Buka [01_Data_Mining_KPI5_Hotel_Bookings.ipynb](01_Data_Mining_KPI5_Hotel_Bookings.ipynb) di **Google Colab** (upload file `.ipynb` ke Google Colab atau buka langsung dari GitHub setelah di-push).
2. Klik **Runtime → Run all** (estimasi total waktu ~1–2 menit).
   - **Tidak perlu upload CSV secara manual & tidak perlu mengulang data cleaning:** Notebook langsung membaca `01_data/processed/hotel_bookings_clean.csv` (hasil ETL Pentaho `01_tr_clean_hotel_bookings.ktr`, `119.208` baris, `id_booking = 1..119208`) bersama `country_iso.csv` dan `portugal_holidays_2015_2017.csv` dari repository GitHub.
3. Setelah seluruh sel selesai, unduh file output dari panel *Files* di sisi kiri Colab (atau hapus tanda `#` pada bagian `files.download(...)` di sel terakhir):
   - `prediksi_kpi5_2017.csv` → simpan ke folder **`01_data/processed/prediksi_kpi5_2017.csv`**
   - `gambar_5_1_cm_feature_importance.png` → untuk **Gambar 5.1** di laporan
   - `gambar_5_1b_roc_curve.png` → grafik pendukung **Kurva ROC** (Modul 2 & 3)
   - `model_rf_kpi5.joblib` → artefak ekspor model (Modul 3)

---

## 2. Integrasi Hasil Prediksi ke Data Warehouse MySQL (Subbab 5.4)

1. Pastikan proses ETL Bab IV (`00_job_master_etl_dw_hotel.kjb`) sudah berjalan sukses (`fact_booking` berisi **119.208 baris**).
2. Buka skrip [`03_star_schema_sql/04_integrasi_prediksi_ml.sql`](../03_star_schema_sql/04_integrasi_prediksi_ml.sql) di **phpMyAdmin (XAMPP)** atau **MySQL Workbench**:
   - Jalankan **Tahap 1** untuk membuat tabel staging `stg_prediksi_kpi5`.
   - Jalankan **Tahap 2** untuk meng-import `prediksi_kpi5_2017.csv` ke `stg_prediksi_kpi5` (via menu **Import** CSV di phpMyAdmin / *Table Data Import Wizard* di Workbench, atau `LOAD DATA LOCAL INFILE`). Cek `COUNT(*)` harus tepat **40.619 baris**.
   - Jalankan **Tahap 3** (`UPDATE fact_booking INNER JOIN stg_prediksi_kpi5 ...`) untuk mengisi kolom `predicted_is_canceled`, `cancel_probability`, dan `predicted_revenue_at_risk`.
   - Jalankan **Tahap 4** untuk memverifikasi sebaran per tahun (`2015 = 0`, `2016 = 0`, `2017 = 40.619`) dan menghitung **KPI 5**.
3. **Cek Konsistensi:** Nilai `predicted_revenue_at_risk_pct` dari query Tahap 4c di MySQL **harus 100% sama** dengan nilai KPI 5 yang tercetak pada **Langkah 10** notebook Google Colab.

---

## 3. Checklist Bahan Laporan Bab V (Sesuai Template Laporan)

| Subbab Laporan | Bahan yang Diambil dari Notebook / MySQL |
| :--- | :--- |
| **5.1 Perumusan Masalah Prediktif & KPI 5** | Penjelasan klasifikasi biner `is_canceled`, rumus *Predicted Revenue-at-Risk Ratio* (Target ≤ 25%, Jan–Ags 2017), dan 3 kolom output di `fact_booking`. |
| **5.2 Persiapan Data & Feature Selection** | Salin **Tabel 5.1** dari output Langkah 3, ditambah hasil cek distribusi target (62,92% vs 37,08%), heatmap korelasi numerik, dan hasil uji **Chi-Square** (Modul 2). |
| **5.3 Pemodelan, Evaluasi & Feature Importance** | Salin **Tabel 5.2** (perbandingan 4 algoritma + SMOTE + Tuned) dari Langkah 8, tempel **`gambar_5_1_cm_feature_importance.png`** sebagai **Gambar 5.1** (Langkah 9), dan jelaskan hasil perbandingan overfitting Train vs Test, SMOTE (Modul 3), serta Top 10 fitur dominan. |
| **5.4 Integrasi Hasil Prediksi ke DW** | Tempel query `UPDATE` + query verifikasi KPI 5 dari `04_integrasi_prediksi_ml.sql` (Tahap 3 & 4) beserta screenshot hasil eksekusinya di MySQL sebagai **Gambar 5.2**. |

---

## 4. Poin Penjelasan Cepat untuk Presentasi

- **Mengapa tidak mengulang data cleaning di Bab V?** Sudah selesai di Bab II & Pentaho Bab IV; di Bab V cukup cek proporsi target, korelasi, uji Chi-Square, dan pembuangan 6 kolom *data leakage*.
- **Mengapa pakai split waktu (2015–2016 latih, 2017 uji)?** Karena seluruh KPI 1–5 dievaluasi pada **Jan–Ags 2017** dan pemisahan waktu mencegah pemesanan grup yang identik masuk ke data latih dan uji sekaligus.
- **Mengapa SMOTE hanya diterapkan di data latih?** Agar data uji 2017 tetap murni mencerminkan kondisi nyata tanpa data sintetis (*anti-leakage*).
- **Mengapa Random Forest mengungguli Decision Tree?** Decision Tree tunggal cenderung menghafal data latih (*overfitting*), sedangkan Random Forest menggabungkan banyak pohon (*ensemble*) dan dibatasi kedalamannya lewat `GridSearchCV` sehingga lebih stabil di data uji 2017.
