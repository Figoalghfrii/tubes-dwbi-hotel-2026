# Tugas Besar DWBI 2026 — Pariwisata & Perhotelan

**Mata Kuliah:** BBK3BAB3 – Data Warehouse dan Business Intelligence  
**Program Studi:** S1 Sistem Informasi, Fakultas Rekayasa Industri, Universitas Telkom  
**Studi Kasus:** Pariwisata & Perhotelan (*Hotel Booking Demand* — City Hotel Lisbon & Resort Hotel Algarve, Portugal)  
**Perspektif Balanced Scorecard:** Keuangan  

---

## Anggota Kelompok (Kelas [XX] – Kelompok [XX])

| No | Nama Lengkap | NIM | Tanggung Jawab Utama |
| :-: | :--- | :--- | :--- |
| 1 | Figo Al Ghifari | 102022400302 | [Isi Bab / Peran] |
| 2 | [Nama Anggota 2] | [NIM] | [Isi Bab / Peran] |
| 3 | [Nama Anggota 3] | [NIM] | [Isi Bab / Peran] |
| 4 | [Nama Anggota 4] | [NIM] | [Isi Bab / Peran] |

---

## Struktur Folder Repository

```text
tubes-dwbi-hotel-2026/
├── 00_referensi/              # Brief tugas, materi W07 & W09, paper asli, referensi tabel KPI, contoh & template laporan
├── 01_data/
│   ├── raw/                   # Dataset utama: hotel_bookings.csv (119.390 x 32)
│   ├── supporting/            # 3 data pendukung: hotel_metadata.csv, country_iso.csv, portugal_holidays_2015_2017.csv
│   └── processed/             # Data hasil cleaning / output prediksi ML untuk integrasi DW & Dashboard
├── 02_eda_colab/              # Notebook Google Colab untuk EDA & audit kualitas data (Bab II)
├── 03_star_schema_sql/        # Skrip SQL DDL Star Schema & query OLAP (Bab III & IV)
├── 04_etl_pentaho/            # File Transformation (.ktr) & Job (.kjb) Pentaho Data Integration (Bab IV)
├── 05_data_mining_colab/      # Notebook Google Colab klasifikasi prediksi pembatalan reservasi (Bab V)
├── 06_dashboard/              # Tautan dashboard online, dokumentasi & aset visualisasi KPI (Bab VI)
├── 07_bukti_ai/               # Rekap tautan & file HTML ekspor bukti penggunaan AI (Lampiran)
├── .gitignore
└── README.md
```

> **Catatan Kolaborasi Laporan:** File laporan utama (`.docx`) disarankan dikerjakan secara kolaboratif melalui **OneDrive (Word Online)** atau **Google Drive** agar tidak terjadi *merge conflict* di Git.

---

## Ringkasan 5 KPI (Perspektif Keuangan — Periode Jan–Ags 2017 vs Jan–Ags 2016)

1. **KPI 1 (Lagging):** Pertumbuhan Pendapatan Kamar (*Room Revenue Growth*) — Target **≥ 20% YoY**
2. **KPI 2 (Lagging):** Pertumbuhan Tarif Kamar Harian Tertimbang (*Weighted ADR Growth*, standar USALI) — Target **≥ 12% YoY**
3. **KPI 3 (Lagging):** Tingkat Hunian Kamar (*Occupancy Rate*) — Target **≥ 85%**
4. **KPI 4 (Lagging):** Tingkat Pembatalan Reservasi (*Cancellation Rate*) — Target **≤ 30%**
5. **KPI 5 (Leading – Data Mining):** *Predicted Revenue-at-Risk Ratio* — Target **≤ 25%**

---

## Alur Kerja Git Singkat untuk Tim

```bash
# 1. Tarik update terbaru sebelum mulai kerja
git pull origin main

# 2. Setelah selesai edit file di folder tugas masing-masing
git add .
git commit -m "feat(bab-2): tambah notebook EDA hotel_bookings"
git push origin main
```
