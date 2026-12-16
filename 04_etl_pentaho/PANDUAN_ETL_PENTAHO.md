# Panduan Lengkap Implementasi ETL di Pentaho Data Integration (Bab IV)

Dokumen ini memandu proses **Extract, Transform, Load (ETL)** dari 4 sumber data CSV (`hotel_bookings.csv` + 3 CSV data pendukung) ke Data Warehouse MySQL **`dw_hotel_kpi`** menggunakan **Pentaho Data Integration (PDI / Spoon)**.

---

## 0. Persiapan Awal (Wajib Sebelum Membuat Transformation)

1. **Pastikan MySQL aktif** (Laragon / XAMPP / MySQL Server) dan script `03_star_schema_sql/01_ddl_star_schema.sql` sudah dijalankan sehingga database `dw_hotel_kpi` beserta 7 tabelnya sudah terbentuk.
2. **Pasang MySQL JDBC Driver di Pentaho:**
   - Unduh `mysql-connector-j-8.x.x.jar` (atau `mysql-connector-java-5.1.x.jar` untuk MySQL lama).
   - Salin file `.jar` ke folder `<folder_pentaho>/data-integration/lib/`.
   - **Restart Pentaho Spoon** agar driver terbaca.
3. **Buat Shared Database Connection di Spoon:**
   - Buat Transformation kosong dulu, buka panel kiri **View → Database connections → klik kanan → New**.
   - Isi pengaturan:
     - **Connection Name:** `dw_hotel_kpi`
     - **Connection Type:** `MySQL` *(jika pakai Connector/J 8 di PDI lama dan error, pilih `Generic database`, URL: `jdbc:mysql://localhost:3306/dw_hotel_kpi?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC`, Driver: `com.mysql.cj.jdbc.Driver`)*
     - **Host Name:** `localhost` | **Port:** `3306` | **Database Name:** `dw_hotel_kpi`
     - **Username:** `root` | **Password:** *(sesuai pengaturan MySQL kamu)*
   - Klik **Test** sampai muncul pesan **OK**, lalu klik **OK**.
   - Klik kanan koneksi `dw_hotel_kpi` → pilih **Share** agar otomatis tersedia di seluruh file `.ktr` dan `.kjb`.

---

## Arsitektur Pipeline ETL (1 Master Job + 8 Transformations)

Simpan seluruh file `.ktr` dan `.kjb` di folder `04_etl_pentaho/`:

| Urutan | Nama File | Fungsi | Target / Output | Jumlah Baris |
|---|---|---|---|---:|
| 1 | `01_tr_clean_hotel_bookings.ktr` | Cleaning, standarisasi, hitung measures, filter 182 baris invalid | `01_data/processed/hotel_bookings_clean.csv` (+ `rejected.csv`) | 119.208 (+182) |
| 2 | `02_tr_dim_waktu.ktr` | Generate kalender harian + lookup `portugal_holidays_2015_2017.csv` | `dw_hotel_kpi.dim_waktu` | 793 |
| 3 | `03_tr_dim_hotel.ktr` | Load `hotel_metadata.csv` (kapasitas kamar) | `dw_hotel_kpi.dim_hotel` | 2 |
| 4 | `04_tr_dim_negara.ktr` | Load `country_iso.csv` (ISO, region, domestik) | `dw_hotel_kpi.dim_negara` | 178 |
| 5 | `05_tr_dim_segmen.ktr` | Ekstrak kombinasi unik segmen, kanal, tipe pelanggan | `dw_hotel_kpi.dim_segmen` | 71 |
| 6 | `06_tr_dim_kamar.ktr` | Ekstrak kombinasi unik kamar & paket makan + deskripsi | `dw_hotel_kpi.dim_kamar` | 31 |
| 7 | `07_tr_dim_deposit.ktr` | Ekstrak tipe deposit unik + deskripsi | `dw_hotel_kpi.dim_deposit` | 3 |
| 8 | `08_tr_fact_booking.ktr` | Lookup 5 FK dimensi + load fakta transaksi | `dw_hotel_kpi.fact_booking` | 119.208 |
| 0 | `00_job_master_etl_dw_hotel.kjb` | Orkestrasi seluruh proses dari truncate hingga selesai | Menjalankan #1 s.d. #8 otomatis | — |

---

## Tahap 1: Data Cleaning & Derivasi (`01_tr_clean_hotel_bookings.ktr`)

Alur step di kanvas Spoon:
`CSV File Input` → `Value Mapper (children)` → `Value Mapper (country)` → `Value Mapper (meal)` → `Value Mapper (bulan)` → `Select Values (Meta-data)` → `Modified JavaScript Value` → `Filter Rows` → `Text File Output (clean)` & `Text File Output (rejected)`

### Konfigurasi Tiap Step:
1. **CSV File Input** *(Input → CSV file input)*:
   - Filename: `${Internal.Entry.Current.Directory}/../01_data/raw/hotel_bookings.csv` *(atau pilih langsung lewat Browse)*.
   - Delimiter: `,` | Enclosure: `"` | Centang **Header row present**.
   - Klik **Get Fields** (samples: `100`).
   - **WAJIB UBAH MANUAL** setelah *Get Fields* agar tidak error di tengah jalan:
     - `children` → ubah Type menjadi **`String`** *(karena ada 4 baris berisi teks `'NA'` yang membuat Pentaho crash jika dibaca Integer)*.
     - `country`, `meal`, `hotel`, `arrival_date_month`, `market_segment`, `distribution_channel`, `reserved_room_type`, `deposit_type`, `customer_type` → pastikan Type = **`String`**.
     - `adr` → Type = **`Number`**, Decimal = **`.`** *(titik)*, Grouping = *(kosongkan)*.
2. **Value Mapper — Clean `children`** *(Transform → Value mapper)*:
   - Fieldname to use: `children` | Target fieldname: *(kosongkan agar menimpa kolom asli)*
   - Mapping: `Source value = NA` → `Target value = 0`.
3. **Value Mapper — Clean `country`**:
   - Fieldname to use: `country` | Target fieldname: *(kosongkan)*
   - Mapping: `Source value = NULL` → `Target value = UNK`.
4. **Value Mapper — Standarisasi `meal`**:
   - Fieldname to use: `meal` | Target fieldname: *(kosongkan)*
   - Mapping: `Source value = Undefined` → `Target value = SC`.
5. **Value Mapper — Konversi Nama Bulan ke Angka**:
   - Fieldname to use: `arrival_date_month` | Target fieldname: **`month_num`**
   - Mapping 12 bulan: `January`→`1`, `February`→`2`, `March`→`3`, `April`→`4`, `May`→`5`, `June`→`6`, `July`→`7`, `August`→`8`, `September`→`9`, `October`→`10`, `November`→`11`, `December`→`12`.
6. **Select Values** *(Transform → Select values)*:
   - Buka tab **Meta-data**, tambahkan 2 baris:
     - `children` → Type: **`Integer`**
     - `month_num` → Type: **`Integer`**
7. **Modified JavaScript Value** *(Scripting → Modified JavaScript value)*:
   - Tempel kode berikut:
     ```javascript
     var id_waktu = arrival_date_year * 10000 + month_num * 100 + arrival_date_day_of_month;
     var total_nights = stays_in_weekend_nights + stays_in_week_nights;
     var total_guests = adults + children + babies;
     var realized_nights = (is_canceled == 0) ? total_nights : 0;
     var potential_revenue = Math.round(adr * total_nights * 100) / 100;
     var realized_revenue = (is_canceled == 0) ? potential_revenue : 0;
     var lost_revenue = (is_canceled == 1) ? potential_revenue : 0;

     var lead_time_group;
     if (lead_time <= 7) {
         lead_time_group = "0-7 hari";
     } else if (lead_time <= 30) {
         lead_time_group = "8-30 hari";
     } else if (lead_time <= 90) {
         lead_time_group = "31-90 hari";
     } else {
         lead_time_group = ">90 hari";
     }
     ```
   - Klik **Get variables** di bagian bawah, lalu pastikan tipenya:
     - `id_waktu`, `total_nights`, `total_guests`, `realized_nights` → **`Integer`**
     - `potential_revenue`, `realized_revenue`, `lost_revenue` → **`Number`**
     - `lead_time_group` → **`String`**
8. **Filter Rows** *(Flow → Filter rows)*:
   - Kondisi:
     - `total_guests` `>` `0`
     - `AND` `adr` `>=` `0`
     - `AND` `adr` `<` `5400`
   - Send 'true' data to step: **`Text File Output (clean)`**
   - Send 'false' data to step: **`Text File Output (rejected)`**
9. **Text File Output (clean)** *(Output → Text file output)*:
   - File name: `${Internal.Entry.Current.Directory}/../01_data/processed/hotel_bookings_clean` | Extension: `csv`
   - Tab Content: Separator `,` | Enclosure `"` | Centang **Header**.
   - Tab Fields: klik **Get Fields**, lalu **WAJIB atur** pada `adr`, `potential_revenue`, `realized_revenue`, `lost_revenue`: Format = **`0.00`**, Decimal = **`.`**, Grouping = *(kosong)* agar tidak memakai koma lokal Windows!
10. **Text File Output (rejected)**:
    - File name: `${Internal.Entry.Current.Directory}/../01_data/processed/hotel_bookings_rejected` | Extension: `csv` (sama seperti di atas).
11. **Jalankan & Cek:** Step `clean` harus menulis tepat **119.208 baris** dan `rejected` tepat **182 baris**. *(Catatan: 31.994 baris identik tidak dihapus karena merepresentasikan booking grup multi-kamar tanpa ID reservasi.)*

---

## Tahap 2: Load 6 Tabel Dimensi

### 2A. `02_tr_dim_waktu.ktr` (Kalender Harian + Hari Libur Portugal → 793 baris)
Alur: `Generate Rows` → `Add Sequence` → `Calculator` → `Modified JS (Atribut Waktu)` → `Stream Lookup` *(dari `CSV File Input: portugal_holidays_2015_2017.csv`)* → `Modified JS (is_holiday)` → `Select Values` → `Table Output (dim_waktu)`

1. **Generate Rows** *(Input → Generate rows)*:
   - Limit: **`793`** (jumlah hari 1 Jul 2015 s.d. 31 Ags 2017).
   - Fields: `Name = start_date` | `Type = Date` | `Format = yyyy-MM-dd` | `Value = 2015-07-01`.
2. **Add Sequence** *(Transform → Add sequence)*:
   - Name of value: **`day_offset`** | Start at value: **`0`** | Increment by: **`1`**.
3. **Calculator** *(Transform → Calculator)*:
   - `tanggal` = `Date A + B days` | Field A: `start_date` | Field B: `day_offset` | Value type: `Date`
   - `tahun` = `Year of date A` | Field A: `tanggal` | Value type: `Integer`
   - `kuartal` = `Quarter of date A (1 to 4)` | Field A: `tanggal` | Value type: `Integer`
   - `bulan` = `Month of date A` | Field A: `tanggal` | Value type: `Integer`
   - `minggu_ke` = `Week of year of date A` | Field A: `tanggal` | Value type: `Integer`
   - `hari` = `Day of month of date A` | Field A: `tanggal` | Value type: `Integer`
   - `dow` = `Day of week of date A` | Field A: `tanggal` | Value type: `Integer`
4. **Modified JavaScript Value (Atribut Waktu)**:
   ```javascript
   var bulanArr = ["", "January", "February", "March", "April", "May", "June",
                   "July", "August", "September", "October", "November", "December"];
   var hariArr  = ["", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

   var id_waktu   = tahun * 10000 + bulan * 100 + hari;
   var nama_bulan = bulanArr[bulan];
   var nama_hari  = hariArr[dow];
   var is_weekend = (dow == 1 || dow == 7) ? 1 : 0;

   var mm = (bulan < 10 ? "0" + bulan : "" + bulan);
   var dd = (hari  < 10 ? "0" + hari  : "" + hari);
   var tanggal_str = tahun + "-" + mm + "-" + dd;
   ```
   - Variables output: `id_waktu` (Integer), `nama_bulan` (String), `nama_hari` (String), `is_weekend` (Integer), `tanggal_str` (String).
5. **CSV File Input (Hari Libur)**: baca `01_data/supporting/portugal_holidays_2015_2017.csv` (semua kolom sebagai `String`).
6. **Stream Lookup** *(Lookup → Stream lookup)*:
   - Hubungkan `Modified JS (Atribut Waktu)` dan `CSV File Input (Hari Libur)` ke `Stream Lookup`.
   - Lookup step: `CSV File Input (Hari Libur)`.
   - Key: Field = `tanggal_str` | LookupField = `holiday_date`.
   - Retrieve: Field = `holiday_name_en` | New name = **`nama_hari_libur`** | Type = `String` | Default = *(kosongkan)*.
7. **Modified JavaScript Value (`is_holiday`)**:
   ```javascript
   var is_holiday = (nama_hari_libur != null && nama_hari_libur != "") ? 1 : 0;
   ```
   - Variable output: `is_holiday` (`Integer`).
8. **Select Values**: pilih tepat 12 kolom: `id_waktu`, `tanggal`, `tahun`, `kuartal`, `bulan`, `nama_bulan`, `minggu_ke`, `hari`, `nama_hari`, `is_weekend`, `is_holiday`, `nama_hari_libur`.
9. **Table Output**: Connection `dw_hotel_kpi`, Target table `dim_waktu`, centang **Specify database fields** → **Get fields**. *(Target: **793 baris**).*

---

### 2B. `03_tr_dim_hotel.ktr` (Data Pendukung `hotel_metadata.csv` → 2 baris)
Alur: `CSV File Input` → `Select Values` → `Table Output`
1. **CSV File Input**: `01_data/supporting/hotel_metadata.csv` (`total_rooms` = `Integer`).
2. **Select Values**: pilih 4 kolom (`hotel_name`, `city`, `country`, `total_rooms`).
3. **Table Output**: Target table `dim_hotel`, centang **Specify database fields** → **Get fields**. *(Target: **2 baris**).*

---

### 2C. `04_tr_dim_negara.ktr` (Data Pendukung `country_iso.csv` → 178 baris)
Alur: `CSV File Input` → `Select Values` → `Table Output`
1. **CSV File Input**: `01_data/supporting/country_iso.csv` (`is_domestic` = `Integer`).
2. **Select Values**: pilih 4 kolom (`country_code`, `country_name`, `region`, `is_domestic`).
3. **Table Output**: Target table `dim_negara`, centang **Specify database fields** → **Get fields**. *(Target: **178 baris**).*

---

### 2D. `05_tr_dim_segmen.ktr` (Segmen Pasar & Kanal → 71 baris)
Alur: `CSV File Input (clean)` → `Select Values` → `Sort Rows` → `Unique Rows` → `Table Output`
1. **CSV File Input**: baca `01_data/processed/hotel_bookings_clean.csv`.
2. **Select Values**: pilih 3 kolom (`market_segment`, `distribution_channel`, `customer_type`).
3. **Sort Rows** *(Transform → Sort rows)*: urutkan berdasarkan 3 kolom tersebut (Ascending `Y`). *(Wajib sebelum Unique Rows!)*
4. **Unique Rows** *(Transform → Unique rows)*: masukkan 3 kolom tersebut di daftar *Fields to compare on*.
5. **Table Output**: Target table `dim_segmen`, centang **Specify database fields** → **Get fields**. *(Target: **71 baris**).*

---

### 2E. `06_tr_dim_kamar.ktr` (Kamar & Paket Makan → 31 baris)
Alur: `CSV File Input (clean)` → `Select Values` → `Sort Rows` → `Unique Rows` → `Value Mapper (meal_description)` → `Table Output`
1. **CSV File Input**: baca `01_data/processed/hotel_bookings_clean.csv`.
2. **Select Values**: pilih `reserved_room_type` dan `meal` (rename `meal` → **`meal_code`**).
3. **Sort Rows**: urutkan berdasarkan `reserved_room_type`, `meal_code`.
4. **Unique Rows**: compare on `reserved_room_type`, `meal_code`.
5. **Value Mapper**: Fieldname to use = `meal_code` | Target fieldname = **`meal_description`**:
   - `BB` → `Bed & Breakfast`
   - `HB` → `Half Board`
   - `FB` → `Full Board`
   - `SC` → `Self Catering`
6. **Table Output**: Target table `dim_kamar`, centang **Specify database fields** → **Get fields**. *(Target: **31 baris**).*

---

### 2F. `07_tr_dim_deposit.ktr` (Tipe Deposit → 3 baris)
Alur: `CSV File Input (clean)` → `Select Values` → `Sort Rows` → `Unique Rows` → `Value Mapper (deposit_description)` → `Table Output`
1. **CSV File Input**: baca `01_data/processed/hotel_bookings_clean.csv`.
2. **Select Values**: pilih `deposit_type`.
3. **Sort Rows**: urutkan berdasarkan `deposit_type`.
4. **Unique Rows**: compare on `deposit_type`.
5. **Value Mapper**: Fieldname to use = `deposit_type` | Target fieldname = **`deposit_description`**:
   - `No Deposit` → `Tidak ada pembayaran deposit di muka`
   - `Non Refund` → `Deposit penuh dibayar di muka dan tidak dapat dikembalikan`
   - `Refundable` → `Deposit sebagian dibayar di muka dan dapat dikembalikan`
6. **Table Output**: Target table `dim_deposit`, centang **Specify database fields** → **Get fields**. *(Target: **3 baris**).*

---

## Tahap 3: Load Tabel Fakta (`08_tr_fact_booking.ktr` → 119.208 baris)

Alur:
`CSV File Input (clean)` → `DB Lookup (dim_hotel)` → `DB Lookup (dim_negara)` → `DB Lookup (dim_segmen)` → `DB Lookup (dim_kamar)` → `DB Lookup (dim_deposit)` → `Select Values` → `Table Output (fact_booking)`

*(Catatan: `id_waktu` sudah berformat integer `YYYYMMDD` yang cocok 100% dengan `dim_waktu.id_waktu`, sehingga tidak perlu lookup tambahan.)*

1. **CSV File Input**: baca `01_data/processed/hotel_bookings_clean.csv` — pastikan kolom `adr`, `potential_revenue`, `realized_revenue`, `lost_revenue` bertipe **`Number`** dengan Decimal **`.`** dan Grouping kosong!
2. **5 Step `Database Lookup`** *(Lookup → Database lookup)* — **WAJIB centang `Enable cache?` dan `Load all data from table`** pada kelima step agar 119.208 baris selesai dalam hitungan detik:
   - **Lookup 1 (`dim_hotel`):** Key `hotel_name = hotel` → Ambil `id_hotel` (`Integer`)
   - **Lookup 2 (`dim_negara`):** Key `country_code = country` → Ambil `id_negara` (`Integer`)
   - **Lookup 3 (`dim_segmen`):** Key `market_segment = market_segment`, `distribution_channel = distribution_channel`, `customer_type = customer_type` → Ambil `id_segmen` (`Integer`)
   - **Lookup 4 (`dim_kamar`):** Key `reserved_room_type = reserved_room_type`, `meal_code = meal` → Ambil `id_kamar` (`Integer`)
   - **Lookup 5 (`dim_deposit`):** Key `deposit_type = deposit_type` → Ambil `id_deposit` (`Integer`)
3. **Select Values**: pilih tepat **25 kolom** untuk `fact_booking`:
   `id_waktu`, `id_hotel`, `id_negara`, `id_segmen`, `id_kamar`, `id_deposit`, `is_canceled`, `lead_time`, `lead_time_group`, `stays_in_weekend_nights`, `stays_in_week_nights`, `total_nights`, `realized_nights`, `adults`, `children`, `babies`, `total_guests`, `adr`, `potential_revenue`, `realized_revenue`, `lost_revenue`, `is_repeated_guest`, `previous_cancellations`, `booking_changes`, `total_of_special_requests`.
   *(Kolom `id_booking` otomatis AUTO_INCREMENT, dan 3 kolom `predicted_*` dibiarkan NULL untuk diisi pada Bab V.)*
4. **Table Output**:
   - Connection: `dw_hotel_kpi` | Target table: `fact_booking`
   - Commit size: **`5000`**
   - Centang **Use batch update for inserts** dan **Specify database fields** → klik **Get fields**.
   - *(Target: **119.208 baris**).*

---

## Tahap 4: Orkestrasi Master Job (`00_job_master_etl_dw_hotel.kjb`)

Buat file baru **File → New → Job**, lalu susun urutan hop (panah hijau *unconditional/success*):

1. **START** *(General → Start)*
2. **SQL** *(Scripting → SQL)* — Connection `dw_hotel_kpi`, agar job aman dijalankan berulang kali:
   ```sql
   SET FOREIGN_KEY_CHECKS = 0;
   TRUNCATE TABLE fact_booking;
   TRUNCATE TABLE dim_deposit;
   TRUNCATE TABLE dim_kamar;
   TRUNCATE TABLE dim_segmen;
   TRUNCATE TABLE dim_negara;
   TRUNCATE TABLE dim_hotel;
   TRUNCATE TABLE dim_waktu;
   SET FOREIGN_KEY_CHECKS = 1;
   ```
3. **Transformation:** `01_tr_clean_hotel_bookings.ktr`
4. **Transformation:** `02_tr_dim_waktu.ktr`
5. **Transformation:** `03_tr_dim_hotel.ktr`
6. **Transformation:** `04_tr_dim_negara.ktr`
7. **Transformation:** `05_tr_dim_segmen.ktr`
8. **Transformation:** `06_tr_dim_kamar.ktr`
9. **Transformation:** `07_tr_dim_deposit.ktr`
10. **Transformation:** `08_tr_fact_booking.ktr` *(wajib terakhir setelah seluruh dimensi terisi)*
11. **Success** *(General → Success)*

---

## Tahap 5: Verifikasi Load & Bahan Screenshot Laporan (Bab IV)

Setelah Master Job selesai tanpa error (centang hijau semua), jalankan query verifikasi pada `03_star_schema_sql/02_olap_kpi_queries.sql` bagian **0** di MySQL. Hasil yang benar **wajib persis**:

| Nama Tabel | Jumlah Baris Seharusnya |
|---|---:|
| `dim_waktu` | 793 |
| `dim_hotel` | 2 |
| `dim_negara` | 178 |
| `dim_segmen` | 71 |
| `dim_kamar` | 31 |
| `dim_deposit` | 3 |
| `fact_booking` | 119.208 |

### Checklist Dokumentasi untuk Laporan Bab IV
- **Gambar 4.1 (Subbab 4.1):** Screenshot kanvas `00_job_master_etl_dw_hotel.kjb` setelah sukses (semua ikon centang hijau).
- **Tabel 4.1 (Subbab 4.2):** Salin ringkasan tahap Extract, Cleaning (`Value Mapper`, `Filter Rows`), Derivasi (`Modified JavaScript Value`), Lookup (`Stream Lookup`, `Database Lookup`), dan Load (`Table Output`).
- **Gambar 4.2 (Subbab 4.2):** Screenshot kanvas `01_tr_clean_hotel_bookings.ktr` dan `08_tr_fact_booking.ktr` beserta panel *Step Metrics* (menunjukkan 119.208 baris masuk & 182 baris tersaring).
- **Subbab 4.3 (Tabel 2×1 SQL & Screenshot):** Tempel query verifikasi `COUNT(*)` + query KPI 1–4 dari `02_olap_kpi_queries.sql` pada baris 1, dan screenshot output MySQL pada baris 2.

---

## Troubleshooting Cepat (Error yang Paling Sering Muncul)

- **`Unparseable number: "NA"` saat baca `hotel_bookings.csv`:** Kolom `children` di `CSV File Input` masih bertipe Integer → ubah jadi **`String`**, baru ganti `NA` → `0` via `Value Mapper`.
- **Error angka/desimal (mis. `101,50` gagal insert ke `DECIMAL`):** Di `CSV File Input` dan `Text File Output`, pastikan kolom `adr` dan kolom `*_revenue` memiliki **Decimal = `.`** dan **Grouping = kosong**.
- **Error `Cannot add or update a child row: a foreign key constraint fails`:** Pastikan `02`–`07` selesai sebelum `08`, `country = NULL` sudah diubah ke `UNK`, dan `meal = Undefined` sudah diubah ke `SC`.
- **Load `fact_booking` sangat lambat (>5 menit):** Aktifkan **Enable cache?** + **Load all data from table** di semua 5 `Database Lookup`, dan centang **Use batch update for inserts** (`Commit size = 5000`) di `Table Output`.
