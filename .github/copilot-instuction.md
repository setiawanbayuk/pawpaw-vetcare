# Instruksi Desain UI PawPaw Vetcare

Gunakan gaya visual premium, soft UI, dan glassmorphism untuk seluruh aplikasi.
Instruksi ini didasarkan pada struktur proyek saat ini, dengan modul utama:
- `lib/features/dashboard/dashboard_screen.dart`
- `lib/features/patients/`
- `lib/features/inventory/`
- `lib/features/pos/`
- `lib/core/theme.dart`

## Tujuan Utama

1. Tampilan premium dan elegan.
2. Suasana lembut dengan warna-warna pastel / teal lembut.
3. Efek glassmorphism pada kartu, panel, app bar, dan background.
4. Perpaduan soft UI / neumorphism ringan pada tombol dan kartu.

## Pedoman Gaya

- Warna utama: `teal` / `tosca` dengan aksen putih, abu lembut, dan sedikit biru muda.
- Background: gradasi halus atau blur ringan dengan nuansa modern.
- Kartu: semi-transparan putih `withOpacity(0.18-0.30)` atau warna pastel.
- Blur: gunakan `BackdropFilter` untuk efek frosted glass pada panel utama.
- Border: sudut melengkung besar (`radius 20-30`) dan border tipis berwarna putih/abu lembut.
- Shadow: gunakan bayangan lembut `blurRadius 20-30`, offset kecil, opacity rendah.
- Typography: font modern seperti `Poppins` atau `Inter`, ukuran bersih, jarak antar teks nyaman.
- Ikon: gunakan ikon outline yang minimal agar penampilan tetap ringkas dan premium.

## Implementasi Tema

- Perbarui `lib/core/theme.dart` agar seluruh aplikasi konsisten menggunakan tema Glassmorphism.
- Pastikan `main.dart` memakai `AppTheme.lightTheme` sebagai tema utama.
- Tetapkan `useMaterial3: true` dan `colorScheme` yang lembut.
- Buat reusable style untuk kaca/overlay, tombol soft, dan kartu.

## Komponen Reusable

Buat satu atau beberapa komponen reusable seperti:
- `GlassCard` / `GlassContainer`
  - `Container` semi-transparan + `BackdropFilter` + `BoxShadow`
- `SoftButton`
  - `ElevatedButton` atau `OutlinedButton` dengan background gradasi halus, radius besar dan shadow very soft.
- `GlassPanel` untuk header / ringkasan data.

## Aplikasi di Setiap Layar

### Dashboard
- Gunakan hero section besar dengan background glass blur.
- Tampilkan ringkasan metrik (pasien, vaksinasi, stok obat, transaki) di kartu glass.
- Sertakan tombol aksi utama `Tambah Pasien` / `Buat Invoice` dengan style premium.
- Hindari tampilan kaku: jaga ruang antar elemen, gunakan spacing nyaman.

### Patients
- Gunakan search bar glass dengan border putih tipis.
- Tampilkan daftar pasien dalam kartu frosted glass.
- Setiap item pasien sebaiknya memiliki label status ringan dan ikon minimal.

### Inventory
- Daftar barang dan stok ditampilkan dalam panel glass.
- Gunakan kartu inventaris dengan tag stok kategori dan highlight warna pastel.
- Tambahkan badge kecil untuk `Low Stock`, `New`, atau `Ready` dengan style soft UI.

### POS
- Buat struk/summary order di dalam kartu kaca.
- Panel checkout dan tombol bayar menggunakan bidang translucent.
- Gunakan efek highlight lembut untuk status total harga dan tombol utama.

## Catatan Khusus

- Jangan gunakan warna gelap atau kontras keras yang merusak nuansa premium soft.
- Prioritaskan kesan lapang, ringan, dan modern.
- Pastikan semua elemen tetap mudah dibaca; tidak semua area harus terlihat seperti kaca.
- Utamakan konsistensi antara halaman dashboard, pasien, inventaris, dan POS.

## Contoh Elemen Glassmorphism

- Background utama: `LinearGradient` halus atau `Image` blur di belakang.
- Kartu: `color: Colors.white.withOpacity(0.15)` + `border: Border.all(color: Colors.white.withOpacity(0.18))`
- Blur: `BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18))`
- Shadow: `BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 24, offset: Offset(0, 12))`

---

Ikuti instruksi ini sebagai pedoman desain ketika menulis atau memperbarui UI di proyek PawPaw Vetcare.