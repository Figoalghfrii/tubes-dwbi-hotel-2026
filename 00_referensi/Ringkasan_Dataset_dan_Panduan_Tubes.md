# Panduan & Ringkasan Dataset Tugas Besar DWBI 2026
**Tema Kelompok:** Pariwisata dan Perhotelan (*Hotel Booking Demand* — City Hotel Lisbon & Resort Hotel Algarve, Portugal)  
**Perspektif Balanced Scorecard:** Keuangan  
**RDBMS:** MySQL (`dw_hotel_kpi`)

---

## 1. Gambaran Umum & Pembagian Tools
Tujuan tugas besar ini adalah membangun **Data Warehouse (Star Schema)** melalui proses **ETL**, menerapkan **Data Mining Prediktif**, dan menyajikannya dalam **Dashboard KPI** berdasarkan perspektif **Balanced Scorecard (BSC — Keuangan)**.

1. **Google Colab (Python):**
   - **Bab II (EDA):** `02_eda_colab/01_EDA_Hotel_Bookings.ipynb` — audit kualitas data mentah, distribusi, outlier, dan baseline KPI awal.
   - **Bab V (Data Mining):** `05_data_mining_colab/01_Data_Mining_KPI5_Hotel_Bookings.ipynb` — pemodelan klasifikasi pembatalan reservasi (4 algoritma: Logistic Regression, Naive Bayes, Decision Tree, Random Forest + eksperimen SMOTE & GridSearchCV) untuk menghitung **KPI 5**.
2. **Pentaho Data Integration (PDI):**
   - **Bab IV (ETL):** `04_etl_pentaho/00_job_master_etl_dw_hotel.kjb` (`01`–`09` `.ktr`) — *full-refresh ETL* (`TRUNCATE` & load) untuk membersihkan data kotor, mengintegrasikan 3 data pendukung ke Star Schema MySQL, serta memuat hasil prediksi ML ke `fact_booking`.
3. **MySQL (`dw_hotel_kpi`) & Looker Studio (Bab III & VI):**
   - Menyimpan Star Schema (1 tabel fakta + 6 tabel dimensi), menjalankan query OLAP, dan menyajikan 5 KPI beserta status **Tercapai / Mendekati / Tidak Tercapai** dan rekomendasi eksekutif.

---

## 2. Profil Dataset Utama (`hotel_bookings.csv`)
- **Sumber Kaggle:** [Hotel Booking Demand Dataset](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand)
- **Paper Asli:** Antonio, de Almeida, & Nunes (2019), *Elsevier Data in Brief* — https://doi.org/10.1016/j.dib.2018.11.126
- **Dimensi Mentah:** `119.390` baris × `32` kolom (`City Hotel`: 79.330 baris; `Resort Hotel`: 40.060 baris).
- **Cakupan Tanggal Kedatangan:** **1 Juli 2015 – 31 Agustus 2017** (`793` hari kalender):
  - 2015: Jul–Des (6 bulan)
  - 2016: Jan–Des (12 bulan penuh)
  - 2017: Jan–Ags (8 bulan)
  - *Periode Evaluasi KPI:* Data Warehouse menyimpan seluruh histori valid (2015–2017), sedangkan pengukuran 5 KPI difokuskan lewat operasi OLAP **Slice** pada periode sebanding **Jan–Ags 2016 (244 hari, kabisat)** vs **Jan–Ags 2017 (243 hari)**.

---

## 3. Aturan Pembersihan Data (ETL Pentaho) & Catatan Grain
1. **Missing Value & Inkonsistensi:**
   - `children`: 4 baris `'NA'` → diisi `0`.
   - `country`: 488 baris `'NULL'` → diisi `'UNK'` (*Unknown*).
   - `meal`: 1.169 baris `'Undefined'` → distandarisasi menjadi `'SC'` (*Self Catering*).
   - `company` (112.593 `'NULL'` / 94,3%) & `agent` (16.340 `'NULL'` / 13,7%) tidak dimuat ke Star Schema dan tidak dipakai di model ML.
2. **Pemfilteran 182 Baris Tidak Valid (`119.390 → 119.208` baris bersih):**
   - `total_guests = 0`: 180 baris (dibuang ke `hotel_bookings_rejected.csv`).
   - `adr < 0` (`-6,38`): 1 baris (dibuang).
   - `adr >= 5.400` (`5.400,00`): 1 baris (dibuang).
   - `total_nights = 0` (715 baris) & `adr = 0` (1.959 baris) tetap dipertahankan sebagai transaksi *day-use*/komplimenter yang valid.
3. **Catatan *Grain* & 31.994 Baris Identik:**
   - Grain `fact_booking` adalah **satu baris per record reservasi kamar valid** dari dataset sumber (`119.208` baris), diidentifikasi secara teknis menggunakan *surrogate key* `id_booking`.
   - Karena dataset publik telah dianonimkan tanpa ID reservasi asli, sebanyak **31.994 baris** dengan kombinasi atribut identik tetap dipertahankan dengan asumsi merepresentasikan pemesanan grup/multi-kamar pada tanggal dan profil yang sama.
4. **Pembedaan 4 Metrik Pendapatan di `fact_booking`:**
   - `potential_revenue` = `adr × total_nights` (seluruh potensi pendapatan reservasi masuk).
   - `realized_revenue` = `potential_revenue` jika `is_canceled = 0`, selain itu `0` (pendapatan terealisasi).
   - `lost_revenue` = `potential_revenue` jika `is_canceled = 1`, selain itu `0` (pendapatan aktual yang hilang akibat batal).
   - `predicted_revenue_at_risk` = `potential_revenue` jika `predicted_is_canceled = 1`, selain itu `0` (estimasi pendapatan berisiko batal berdasarkan hasil klasifikasi ML).

---

## 4. Tiga Dataset Pendukung (`01_data/supporting/`)
1. **`country_iso.csv` (178 baris):** Memetakan 100% kode ISO-3 di dataset (termasuk `'CN'`, `'TMP'`, dan `'UNK'`) ke `country_name`, `region`, dan `is_domestic` (`1` untuk `PRT`) untuk `dim_negara`.
2. **`portugal_holidays_2015_2017.csv` (35 baris):** Daftar hari libur nasional resmi Portugal 2015–2017 (`24` hari jatuh pada rentang Jul 2015 – Ags 2017) untuk memperkaya `dim_waktu` (`is_holiday`, `nama_hari_libur`).
3. **`hotel_metadata.csv` (2 baris):** Menyimpan lokasi hotel dan estimasi kapasitas operasional kamar berdasarkan rekonstruksi puncak kamar terisi harian (*peak concurrent occupied rooms* + buffer ~2%) untuk menghitung KPI 3:
   - **City Hotel (Lisbon):** **230 kamar** (puncak terisi = 226 kamar).
   - **Resort Hotel (Algarve):** **190 kamar** (puncak terisi = 187 kamar).
   - **Total Kapasitas:** **420 kamar**.

---

## 5. Hasil Data Mining / Machine Learning (Bab V)
- **Target (`y`):** Klasifikasi biner `is_canceled` (`0` = Tidak Batal, `1` = Batal).
- **Pencegahan *Data Leakage*:** Kolom pasca-kejadian (`reservation_status`, `reservation_status_date`, `assigned_room_type`, `realized_nights`, `realized_revenue`, `lost_revenue`) dikeluarkan dari fitur.
- **Skema Split Temporal:** Train `2015–2016` (`78.589` baris) → Test `Jan–Ags 2017` (`40.619` baris).
- **Perbandingan 6 Model pada Data Uji Jan–Ags 2017:**
  - **Model Terpilih (`Random Forest + SMOTE`):** Accuracy **77,14%**, Precision **76,10%**, Recall **59,77%**, **F1-Score 66,95%**, ROC-AUC **83,92%**.
  - *Random Forest (Default):* Accuracy 76,83%, F1 64,80%, ROC-AUC 84,12%.
  - *Random Forest (Tuned — GridSearchCV):* Accuracy 77,02%, Precision 80,26%, F1 64,53%, **ROC-AUC 85,92%**.
  - *Logistic Regression:* Accuracy 76,43%, F1 62,82%, ROC-AUC 83,42%.
  - *Decision Tree:* Accuracy 72,23%, F1 61,58%, ROC-AUC 69,76%.
  - *Naive Bayes (`GaussianNB`):* Accuracy 65,55%, F1 58,02%, ROC-AUC 70,99%.
- **Top 5 *Feature Importance*:** `lead_time` (~15,9%), `adr` (~11,3%), `is_domestic` (~9,0%), `total_of_special_requests` (~9,0%), dan `deposit_type_Non Refund` (~8,2%).
- **Mekanisme KPI 5:** Model memprediksi kelas biner pembatalan (`0/1`), lalu nilai `predicted_revenue_at_risk` dihitung dengan mengalikan prediksi batal tersebut terhadap `potential_revenue` setiap reservasi dan dimuat ke `fact_booking` via Pentaho (`09_tr_load_ml_prediction.ktr`).

---

## 6. Matriks 5 KPI Final & Hasil Aktual Terverifikasi (Bab I & VI)

| No | Perspektif / Objective | KPI (SMART) | Rumus | Data (`Tabel.Kolom`) | Target | Hasil Aktual (Jan–Ags 2017) | Status |
| :-: | :--- | :--- | :--- | :--- | :-: | :--- | :-: |
| 1 | **Keuangan:** Pertumbuhan Pendapatan | Meningkatkan total pendapatan kamar terealisasi Jan–Ags 2017 minimal 20% dibanding Jan–Ags 2016 | `((Rev_2017 - Rev_2016) / Rev_2016) × 100%`; `Rev = SUM(realized_revenue)` | `fact_booking.realized_revenue`, `dim_waktu.tahun, bulan` | **≥ 20%** (YoY) | `€7.961.035,54 → €9.808.729,64` (**+23,21% YoY**, pencapaian 116,05%) | **Hijau (Tercapai)** |
| 2 | **Keuangan:** Efektivitas Tarif Kamar | Meningkatkan Weighted ADR (standar USALI) Jan–Ags 2017 minimal 12% dibanding Jan–Ags 2016 | `((ADR_2017 - ADR_2016) / ADR_2016) × 100%`; `ADR = SUM(realized_revenue) / SUM(realized_nights)` | `fact_booking.realized_revenue`, `fact_booking.realized_nights`, `dim_waktu.tahun, bulan` | **≥ 12%** (YoY) | `€100,27 → €113,14` (**+12,83% YoY**, pencapaian 106,92%) | **Hijau (Tercapai)** |
| 3 | **Keuangan:** Utilisasi Kapasitas | Mencapai tingkat hunian kamar (*Occupancy Rate*) minimal 85% pada Jan–Ags 2017 dari kapasitas 420 kamar | `(SUM(realized_nights) / (SUM(total_rooms) × jumlah_hari)) × 100%` | `fact_booking.realized_nights`, `dim_hotel.total_rooms`, `dim_waktu.tanggal` | **≥ 85%** | **84,94%** *(2016: 77,47%; pencapaian 99,93%)* | **Kuning (Mendekati)** |
| 4 | **Keuangan:** Pengendalian Kebocoran | Menekan tingkat pembatalan reservasi (*Cancellation Rate*) Jan–Ags 2017 maksimal 30% | `(SUM(is_canceled) / COUNT(id_booking)) × 100%` | `fact_booking.is_canceled`, `fact_booking.id_booking`, `dim_waktu.tahun, bulan` | **≤ 30%** | **38,74%** *(City 42,56%, Resort 30,78%; pencapaian 77,44%; Actual Lost Revenue €7,22 juta / 42,41%)* | **Merah (Tidak Tercapai)** |
| 5 | **Keuangan:** Mitigasi Risiko Prediktif *(Leading – ML)* | Menjaga rasio potensi pendapatan berisiko batal (*Predicted Revenue-at-Risk Ratio*) maksimal 25% pada Jan–Ags 2017 | `(SUM(predicted_revenue_at_risk) / SUM(potential_revenue)) × 100%` | `fact_booking.predicted_revenue_at_risk`, `fact_booking.potential_revenue`, `fact_booking.predicted_is_canceled` | **≤ 25%** | **30,94%** *(€5.270.299,69 dari €17.032.309,54; 12.358 booking diprediksi batal; pencapaian 80,80%)* | **Kuning (Mendekati)** |

---

## 7. Status Progres Pengerjaan
1. ✅ **Bab I (BSC & 5 KPI):** Final & tersinkronisasi penuh.
2. ✅ **Bab II (EDA & 3 Data Pendukung):** Selesai di Google Colab + 3 CSV siap.
3. ✅ **Bab III (Star Schema & SQL MySQL):** DDL, diagram ERD, query OLAP, JOIN, & integrasi ML selesai.
4. ✅ **Bab IV (ETL Pentaho):** 1 Master Job (`00`) + 9 Transformations (`01`–`09`) siap jalan ke Aiven MySQL.
5. ✅ **Bab V (Data Mining Colab):** Notebook selesai dijalankan (`Random Forest + SMOTE`, KPI 5 = 30,94%, `prediksi_kpi5_2017.csv` siap).
6. ⬜ **Bab VI (Dashboard Looker Studio & Rekomendasi Eksekutif):** Tahap berikutnya.
7. ⬜ **Laporan Akhir (`.docx` → `.pdf`) & Lampiran Bukti AI (`07_bukti_ai/`):** Tahap finalisasi.
