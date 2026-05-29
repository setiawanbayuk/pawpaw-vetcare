# Instruksi Desain UI PawPaw Vetcare

Gunakan gaya visual **Premium Dark Glassmorphism** (Aurora Dark Theme) untuk seluruh aplikasi.
Instruksi ini didasarkan pada struktur proyek saat ini, dengan modul utama:
- `lib/features/dashboard/dashboard_screen.dart`
- `lib/features/patients/`
- `lib/features/inventory/`
- `lib/features/pos/`
- `lib/core/theme.dart`

## Tujuan Utama

1. Tampilan premium, sangat modern, dan futuristik (*Dark Mode*).
2. Suasana misterius namun elegan dengan perpaduan gradasi gelap (Navy/Indigo) dan aksen pendaran (glowing) ungu/magenta.
3. Efek *dark glassmorphism* pada kartu, panel, dan *app bar* yang seolah melayang di atas *background* bergradasi.
4. Tipografi yang tebal, kontras tinggi, dan bersih.

## Pedoman Gaya

- **Warna Background Utama:** Gradasi dalam dari Deep Navy (`#0F172A`) ke Dark Indigo/Purple (`#1E1B4B`). Jangan gunakan warna hitam pekat murni (`#000000`).
- **Warna Aksen (Active):** Ungu terang / Magenta (seperti `#A855F7` atau `#D946EF`) untuk tombol aktif, *chip* yang dipilih, atau ikon navigasi yang sedang aktif.
- **Warna Teks:** Putih bersih (`#FFFFFF`) untuk teks utama/angka metrik besar, dan abu-abu terang/muted (`#9CA3AF`) untuk teks sekunder/label.
- **Kartu (Glass):** Gelap translusen, menggunakan warna putih dengan tingkat *opacity* sangat rendah (`0.05 - 0.10`) dipadukan dengan *blur* yang kuat.
- **Border:** Tipis dan samar menggunakan garis putih transparan (`Colors.white.withOpacity(0.1)`), memberikan efek pantulan cahaya di tepi kaca.
- **Sudut (Border Radius):** Sangat membulat (*rounded*). Gunakan `radius 24` hingga `32` untuk kartu utama.
- **Ikon & Tombol:** Gunakan ikon *outline* minimalis. Untuk tombol opsi/filter, gunakan bentuk *pill* (kapsul melingkar penuh).

## Implementasi Tema

- Perbarui `lib/core/theme.dart` menjadi mode gelap (`Brightness.dark`).
- Tetapkan `useMaterial3: true` dengan `colorScheme` berdasar warna *deep purple/indigo*.
- Buat *reusable style* untuk kartu kaca gelap, tombol *glowing*, dan teks kontras tinggi.

## Komponen Reusable

Buat satu atau beberapa komponen reusable seperti:
- **`DarkGlassCard`**
  - `Container` dengan `color: Colors.white.withOpacity(0.05)` + `BackdropFilter` (blur tinggi) + `Border` tipis putih translusen.
- **`NeonAccentButton`** / **`ActiveChip`**
  - Bentuk *pill* melengkung sempurna dengan warna latar ungu/magenta terang untuk penanda status aktif.
- **`FloatingActionBtn`**
  - Tombol aksi berbentuk lingkaran kecil yang melayang dengan *soft drop shadow*.

## Aplikasi di Setiap Layar

### Dashboard
- Gunakan teks ukuran raksasa (*large typography*) di area *header* untuk menampilkan metrik utama (misal: "38.2" untuk Total Pasien Hari Ini), mirip gaya indikator suhu/energi.
- Sediakan deretan *chip* filter berbentuk kapsul (misal: Semua, Kucing, Anjing) di bawah *header*.
- Kartu menu utama memiliki *background* gelap semi-transparan dengan ikon sederhana di pojok kiri atas.

### Patients
- Gunakan *search bar* gelap dengan *border* putih sangat tipis.
- Tampilkan daftar pasien dalam kartu *dark frosted glass*.
- Gunakan *toggle switch* bergaya iOS modern atau *badge* warna aksen untuk menandai status pasien (Rawat Inap / Selesai).

### Inventory
- Daftar barang ditampilkan dalam grid / panel kaca gelap.
- Gunakan aksen teks yang menyala (putih terang) untuk nama barang, dan teks redup untuk jumlah stok.
- *Badge* kategori gunakan *background* transparan dengan teks warna aksen ungu/magenta.

### POS
- Buat struk digital / ringkasan tagihan di dalam kartu kaca melengkung besar.
- Panel total harga di bagian bawah menggunakan bidang warna solid ungu gelap atau *glass* pekat dengan angka Total berwarna putih besar.
- Tombol bayar gunakan warna aksen ungu terang agar sangat mengundang untuk diklik.

## Catatan Khusus

- Jaga agar aplikasi tetap terlihat bersih; beri jarak (*padding* dan *margin*) yang luas antar elemen. Jangan membuat *layout* yang berdesakan.
- Pastikan teks selalu terbaca dengan baik di atas *background blur*. Gunakan `Colors.white` untuk data penting.
- Utamakan konsistensi *corner radius* besar (24-32px) di seluruh kartu dan laci bawah (*bottom sheet*).

## Contoh Elemen Code Glassmorphism Gelap

- **Background utama:**
  ```dart
  decoration: BoxDecoration(
    gradient: LinearGradient(
      colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF311042)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  )