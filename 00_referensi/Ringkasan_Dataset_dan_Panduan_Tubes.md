# Panduan & Ringkasan Dataset Tugas Besar DWBI 2026
**Tema Kelompok:** Pariwisata dan Perhotelan

---

## 1. Gambaran Umum Tugas Besar
Tujuan tugas besar ini adalah membangun **Data Warehouse (Star Schema)** melalui proses **ETL**, menerapkan **Data Mining Prediktif**, dan menampilkannya dalam **Dashboard KPI** berdasarkan perspektif **Balanced Scorecard (BSC)**.

### Pembagian Tools yang Digunakan:
1. **Google Colab (Python):**
   * Digunakan untuk **EDA (Bab 3)**: Mengecek kondisi awal data mentah, melihat distribusi data, dan mencatat masalah pada data (seperti nilai kosong/NULL, duplikat, dan anomali).
   * Digunakan untuk **Data Mining (Bab 6)**: Melatih model prediksi (misalnya: prediksi pembatalan reservasi hotel).
2. **Pentaho Data Integration (PDI):**
   * Digunakan untuk **ETL (Bab 5)**: **Membersihkan data kotor** yang ditemukan saat EDA, menggabungkan data utama dengan data pendukung, lalu memasukkannya ke dalam tabel-tabel Star Schema di database (RDBMS).
3. **RDBMS (MySQL / PostgreSQL) & Dashboard (Power BI / Tableau / Looker Studio / Metabase):**
   * Menyimpan tabel Star Schema dan memvisualisasikan minimal **5 KPI** (beserta status **Tercapai / Tidak Tercapai**).

---

## 2. Profil Dataset Utama (`hotel_bookings.csv`)
* **Sumber Kaggle:** [Hotel Booking Demand Dataset](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand)
* **Paper/Jurnal Asli:** [Antonio, de Almeida, & Nunes (2019) - Elsevier Data in Brief](https://doi.org/10.1016/j.dib.2018.11.126)
* **Jumlah Data:** `119.390` baris dan `32` kolom.
* **Objek Data:** Data pemesanan (reservasi) dari 2 hotel di Portugal:
  1. **City Hotel** (di kota Lisbon) – 79.330 reservasi.
  2. **Resort Hotel** (di kawasan wisata Algarve) – 40.060 reservasi.
* **Periode Waktu Kedatangan:** **Juli 2015 – Agustus 2017**
  * **2015:** Juli – Desember (6 bulan)
  * **2016:** Januari – Desember (12 bulan penuh)
  * **2017:** Januari – Agustus (8 bulan)
  * *Catatan Penting KPI:* Karena tahun 2015 dan 2017 bulannya tidak penuh, jika ingin membandingkan kinerja antar-tahun (YoY), bandingkan periode bulan yang sama (misal: **Jan–Ags 2017 vs Jan–Ags 2016**).

---

## 3. Masalah Data yang Ditemukan (Untuk Dicatat di EDA & Dibersihkan di Pentaho)
Data mentah `hotel_bookings.csv` memiliki beberapa masalah yang **wajib dibersihkan di Pentaho saat ETL**:

1. **Nilai Kosong (Missing Values) Tertulis Sebagai Teks:**
   * Kolom `company` (112.593 baris), `agent` (16.340 baris), dan `country` (488 baris) berisi teks `"NULL"`.
   * Kolom `children` (4 baris) berisi teks `"NA"`.
   * Kolom `meal` (1.169 baris), `distribution_channel` (5 baris), dan `market_segment` (2 baris) berisi teks `"Undefined"` (khusus `meal`, `"Undefined"` artinya sama dengan `"SC"` atau *Self-Catering* / tanpa paket makan).
2. **Data Tidak Masuk Akal (Anomali & Outlier):**
   * Ada **180 baris** dengan total tamu = 0 (`adults + children + babies = 0`). Ini harus dihapus/difilter di Pentaho.
   * Pada kolom harga kamar per malam (`adr`), ada **1 baris bernilai negatif (`-6.38`)** dan **1 baris bernilai terlalu ekstrem (`5400.0`)**.
3. **Kolom Tambahan yang Perlu Dihitung di Pentaho (Derived Measures):**
   * `total_nights` (Total Malam Menginap) = `stays_in_weekend_nights + stays_in_week_nights`
   * `total_guests` (Total Tamu) = `adults + children + babies`
   * `total_revenue` (Total Pendapatan Kamar) = `adr * total_nights`
4. **Hati-hati Saat Data Mining (Data Leakage):**
   * Saat membuat model prediksi pembatalan (`is_canceled`) di Colab, kolom `reservation_status`, `reservation_status_date`, dan `assigned_room_type` **harus dibuang** dari fitur model karena kolom tersebut baru diketahui setelah tamu batal atau check-in.

---

## 4. Data Pendukung yang Dibutuhkan
Sesuai aturan Tugas Besar, kita wajib mengintegrasikan **Data Utama** dengan **Data Pendukung** di Pentaho. Berikut data pendukung yang kita gunakan beserta sumber resminya:

### A. Data Negara & Benua (`country_iso`)
* **Masalah di data utama:** Kolom `country` hanya berisi kode 3 huruf (misal: `PRT`, `GBR`, `FRA`).
* **Fungsi data pendukung:** Menambahkan **Nama Lengkap Negara**, **Sub-Region**, dan **Benua** (*Europe, Asia, Americas, dll.*) agar bisa dianalisis per wilayah di dashboard.
* **Link Sumber:**
  * Kaggle: https://www.kaggle.com/datasets/lukes/iso-3166-countries-with-regional-codes
  * GitHub CSV: https://github.com/lukes/ISO-3166-Countries-with-Regional-Codes/blob/master/all/all.csv

### B. Data Hari Libur Nasional Portugal 2015–2017 (`portugal_holidays`)
* **Masalah di data utama:** Hanya ada tanggal, bulan, dan tahun kedatangan tanpa keterangan hari libur.
* **Fungsi data pendukung:** Menandai apakah tanggal kedatangan tamu bertepatan dengan hari libur nasional di Portugal (`is_holiday` & `holiday_name`) untuk memperkaya tabel `dim_waktu`.
* **Link Sumber (Nager.Date Open Data):**
  * Halaman Utama: https://date.nager.at/PublicHoliday/Portugal
  * CSV 2015: https://date.nager.at/PublicHoliday/Country/PT/2015/CSV
  * CSV 2016: https://date.nager.at/PublicHoliday/Country/PT/2016/CSV
  * CSV 2017: https://date.nager.at/PublicHoliday/Country/PT/2017/CSV

### C. Data Metadata & Kapasitas Kamar Hotel (`hotel_metadata`)
* **Masalah di data utama:** Tidak ada jumlah total kapasitas kamar hotel untuk menghitung KPI **Tingkat Hunian Kamar (*Occupancy Rate*)**.
* **Fungsi data pendukung:** Menyimpan informasi lokasi hotel (`City Hotel = Lisbon`, `Resort Hotel = Algarve`) dan kapasitas kamar tersedia berdasarkan paper asli (Antonio et al., 2019) & rekonstruksi puncak kamar terisi harian (*peak concurrent occupied rooms*):
  * **City Hotel:** Kapasitas **230 kamar** (puncak terisi di data = 226 kamar).
  * **Resort Hotel:** Kapasitas **190 kamar** (puncak terisi di data = 187 kamar).
* **Link Sumber:** Paper asli dataset di ScienceDirect: https://doi.org/10.1016/j.dib.2018.11.126

---

## 5. Rencana Data Mining / Machine Learning (Bab 6)

Sesuai instruksi Tugas Besar, kita wajib menerapkan **1 metode data mining prediktif** pada satu atau lebih KPI.

### A. Target yang Diprediksi (`Y`)
* **Prediksi Pembatalan Reservasi (Klasifikasi)** – Memprediksi kolom **`is_canceled`**:
  * `1` = Batal (*Canceled / No-Show*)
  * `0` = Tidak Batal (*Check-Out* / Jadi Menginap)
* **Algoritma yang Digunakan (di Google Colab):** *Random Forest Classifier* atau *XGBoost Classifier*.
* **Kaitannya dengan KPI:** Menghitung **Prediksi Tingkat Pembatalan Reservasi** dan **Estimasi Pendapatan yang Berisiko Hilang (*Revenue at Risk*)** agar manajemen hotel bisa menyiapkan strategi pencegahan (misal: kebijakan deposit atau pengingat konfirmasi).

### B. Mengapa Perlu *Feature Selection* (Seleksi Fitur dari 32 Kolom)?
Dari total **32 kolom**, kita **tidak boleh** memasukkan semuanya secara mentah ke dalam model karena alasan berikut:
1. **Membuang Kolom *Data Leakage* (Bocoran Jawaban - 3 Kolom):**
   * `reservation_status`, `reservation_status_date`, dan `assigned_room_type` wajib dibuang karena nilainya baru diketahui setelah tamu batal atau saat tamu sudah *check-in*.
2. **Membuang Kolom yang Terlalu Banyak Kosong / ID (2 Kolom):**
   * `company` (94,3% kosong/`NULL`) dan `agent` (berupa ratusan kode angka ID agen, sudah diwakili oleh `market_segment` dan `distribution_channel`).
3. **Membuang Kolom Tanggal yang Redundan (3 Kolom):**
   * `arrival_date_year`, `arrival_date_week_number`, dan `arrival_date_day_of_month` dibuang karena informasi musimannya sudah diwakili oleh `arrival_date_month`.
4. **Memilih Top 10–15 Fitur Terbaik (`X`) dengan *Correlation* & *Feature Importance*:**
   * Fitur utama yang digunakan: `deposit_type`, `lead_time`, `adr`, `total_of_special_requests`, `market_segment`, `previous_cancellations`, `booking_changes`, `country`, `customer_type`, `required_car_parking_spaces`, `total_nights`, dan `hotel`.
   * Hasil *Feature Importance* ini juga akan dipakai di **Dashboard (Bab 7)** sebagai dasar **Rekomendasi bagi Tim Eksekutif** (faktor apa yang paling memicu tamu membatalkan pesanan).

---

## 6. Perumusan Objective, Balanced Scorecard (BSC), dan Tabel KPI (Bab 2 Laporan)

Berikut adalah tabel **5 KPI SMART** yang sudah disesuaikan dengan format standar perkuliahan (`referensi_tabel_kpi.png`):

| Perspektif / Objective | KPI (SMART) | Rumus | Data (Tabel.Kolom) | Target | Visualisasi |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Keuangan:**<br>Meningkatkan pendapatan kamar dan utilisasi kapasitas hotel | Meningkatkan total pendapatan kamar (*Room Revenue*) dari reservasi yang terealisasi (*Check-Out*) pada periode Jan–Ags 2017 minimal 20% dari Jan–Ags 2016 | `(Revenue 2017 − Revenue 2016) ÷ Revenue 2016 × 100%`<br>*(Revenue = Σ (adr × total_nights) untuk is_canceled = 0)* | `fact_booking.total_revenue`, `fact_booking.is_canceled`, `dim_waktu.tahun`, `dim_waktu.bulan` | **≥ 20% YoY** (Jan–Ags 2017 vs Jan–Ags 2016) – *Dasar: target ekspansi pendapatan tahunan manajemen hotel* | **Sparkline & Text-based KPI Card** (menampilkan tren pendapatan 8 bulan dan % pertumbuhan YoY) |
| **Keuangan:**<br>Meningkatkan pendapatan kamar dan utilisasi kapasitas hotel | Meningkatkan rata-rata tarif kamar harian (*Average Daily Rate* / ADR) pada reservasi yang terealisasi periode Jan–Ags 2017 minimal 12% dari Jan–Ags 2016 | `(ADR 2017 − ADR 2016) ÷ ADR 2016 × 100%`<br>*(ADR = AVG(adr) untuk is_canceled = 0)* | `fact_booking.adr`, `fact_booking.is_canceled`, `dim_waktu.tahun`, `dim_waktu.bulan`, `dim_hotel.hotel_name` | **≥ 12% YoY** (Jan–Ags 2017 vs Jan–Ags 2016) – *Dasar: penyesuaian tarif kamar dan strategi upselling tipe kamar* | **Text-based Scorecard & Bar Chart** (membandingkan kenaikan ADR antar tipe hotel dan tipe kamar) |
| **Keuangan:**<br>Meningkatkan pendapatan kamar dan utilisasi kapasitas hotel | Mencapai tingkat hunian kamar (*Occupancy Rate*) rata-rata minimal 85% dari total kapasitas kamar tersedia sepanjang periode Jan–Ags 2017 | `(Σ Malam Kamar Terisi ÷ (Total Kapasitas Kamar × Jumlah Hari)) × 100%` | `fact_booking.total_nights`, `fact_booking.is_canceled`, `dim_hotel.total_rooms`, `dim_waktu.tanggal` | **≥ 85%** (Nilai absolut Jan–Ags 2017) – *Dasar: benchmark okupansi optimal industri perhotelan dari total kapasitas 420 kamar* | **Bullet Graph** (menampilkan nilai aktual 84,94% terhadap garis target 85% beserta rentang buruk/cukup/baik) |
| **Keuangan:**<br>Menekan risiko kehilangan pendapatan akibat pembatalan reservasi | Menekan tingkat pembatalan reservasi (*Cancellation Rate*) agar tidak melebihi batas maksimal 30% dari seluruh reservasi pada periode Jan–Ags 2017 | `(Σ Reservasi Batal ÷ Total Reservasi Masuk) × 100%` | `fact_booking.is_canceled`, `fact_booking.booking_id`, `dim_waktu.tahun`, `dim_waktu.bulan`, `dim_segmen.market_segment` | **≤ 30%** (Nilai absolut Jan–Ags 2017) – *Dasar: batas toleransi maksimum pembatalan agar arus kas operasional tetap stabil* | **Gauge Chart & Drill-down Bar Chart** (menampilkan posisi aktual 38,74% di zona merah serta breakdown per segmen pasar & negara) |
| **Keuangan:**<br>Menekan risiko kehilangan pendapatan akibat pembatalan reservasi | Menekan rasio potensi kehilangan pendapatan dari reservasi yang diprediksi batal (*Predicted Revenue-at-Risk Ratio*) hingga maksimal 25% dari total potensi pendapatan kotor pada periode Jan–Ags 2017 | `(Σ Revenue Reservasi Diprediksi Batal ÷ Σ Gross Booking Revenue) × 100%`<br>*(Hasil prediksi klasifikasi Machine Learning)* | `fact_booking.predicted_is_canceled`, `fact_booking.total_revenue`, `dim_waktu.tahun`, `dim_waktu.bulan` | **≤ 25%** (Nilai absolut Jan–Ags 2017, akurasi model ≥ 85%) – *Dasar: mitigasi dini (leading indicator) terhadap potensi pendapatan hilang* | **Bullet Graph & Horizontal Bar Chart** (menampilkan rasio Revenue-at-Risk terhadap target 25% dan Feature Importance) |

### Ringkasan Hasil Aktual dari Dataset (Jan–Ags 2016 vs Jan–Ags 2017):
* **KPI 1 (Pertumbuhan Pendapatan Kamar):** `€7.961.036` $\rightarrow$ `€9.808.730` (**+23,21% YoY** vs Target ≥ 20%) $\rightarrow$ 🟢 **HIJAU (Tercapai - 102,7%)**
* **KPI 2 (Pertumbuhan ADR):** `€97,81` $\rightarrow$ `€111,54` (**+14,04% YoY** vs Target ≥ 12%) $\rightarrow$ 🟢 **HIJAU (Tercapai - 101,8%)**
* **KPI 3 (Tingkat Hunian Kamar / Occupancy):** **84,94%** vs Target ≥ 85% (*City Hotel: 85,80% [Hijau], Resort Hotel: 83,91% [Kuning]*) $\rightarrow$ 🟡 **KUNING (Perlu Perhatian - 99,9%)**
* **KPI 4 (Tingkat Pembatalan Reservasi):** **38,74%** vs Target ≤ 30% (*City Hotel: 42,56%, Resort Hotel: 30,78%*) $\rightarrow$ 🔴 **MERAH (Tidak Tercapai)**
* **KPI 5 (Predicted Revenue-at-Risk Ratio - Data Mining):** **42,41%** (`€7,22 Juta` dari `€17,03 Juta`) vs Target ≤ 25% (namun model ML berhasil mendeteksi dengan akurasi **>85%**) $\rightarrow$ 🔴 **MERAH pada Risiko Revenue** / 🟢 **HIJAU pada Akurasi Prediksi Model**

---

## 7. Rencana Langkah Pengerjaan Selanjutnya
1. ✅ **Tahap 1 (BSC & KPI):** Selesai dirumuskan sesuai format tabel referensi kuliah.
2. **Tahap 2 (EDA di Colab & Data Pendukung):** Menyiapkan file CSV data pendukung dan membuat notebook Google Colab untuk analisis data awal (EDA).
3. **Tahap 3 (Star Schema & SQL):** Merancang tabel Fakta & Dimensi beserta kode SQL (`CREATE TABLE` / DDL).
4. **Tahap 4 (ETL di Pentaho):** Membersihkan `hotel_bookings.csv`, menggabungkannya dengan data pendukung, dan memasukkannya ke database Star Schema.
5. **Tahap 5 (Data Mining & Dashboard):** Membuat model prediksi pembatalan reservasi (beserta *Feature Selection*) di Colab dan menyusun Dashboard KPI.


