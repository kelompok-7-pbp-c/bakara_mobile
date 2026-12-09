# Bakara — Aplikasi Mobile Berbagi Barang Mahasiswa UI (Kelompok 7 PBP C)

## 1. Nama Aplikasi
**Bakara** (*Mobile App*)

## 2. Daftar Anggota Kelompok
- Faatir Wibowo Rachmad — 2506595146
- Kesya Clara Dania — 2506656892
- Nurul Zakyah Ovi — 2506617582
- James Adi Putra — 2506624644
- Darrel Rifathir Arwa — 2506536420

## 3. Deskripsi Aplikasi
**Bakara** adalah aplikasi *mobile* berbagi barang khusus mahasiswa Universitas Indonesia yang memungkinkan mahasiswa untuk membeli, meminjam, atau mendonasikan barang yang sudah tidak digunakan kepada sesama mahasiswa di lingkungan Universitas Indonesia, baik antar kakak tingkat maupun adik tingkat.

Aplikasi ini dirancang terutama bagi mahasiswa baru dan mahasiswa perantauan yang sering membutuhkan berbagai perlengkapan saat mulai tinggal di kos atau asrama serta menjalani perkuliahan di Universitas Indonesia—misalnya gantungan baju, lampu belajar, penanak nasi (*rice cooker*), buku kuliah, kalkulator, kabel, alat makan, maupun perlengkapan kos lainnya. Alih-alih selalu membeli barang baru, mahasiswa dapat mencari barang yang dibutuhkan melalui aplikasi Bakara dan memperolehnya dari kakak tingkat yang sudah tidak membutuhkannya.

### Proposisi Nilai (*Value Proposition*)
- **Tujuan dan Visi Aplikasi:** Membangun ekosistem berbagi dan penggunaan kembali (*reuse*) barang layak pakai di lingkungan Universitas Indonesia berbasis aplikasi *mobile*, sehingga mahasiswa dapat memenuhi kebutuhan perkuliahan dan tempat tinggal tanpa harus selalu membeli barang baru.
- **Permasalahan yang Diselesaikan:**
  - Mahasiswa baru atau perantau sering kali terpaksa membeli barang baru, padahal barang serupa yang masih layak pakai tersedia di sekitar mereka.
  - Banyak barang milik mahasiswa tingkat akhir yang masih layak pakai tetapi tidak lagi digunakan.
  - Barang yang tidak terpakai berpotensi menjadi limbah meskipun masih memiliki nilai guna.
  - Informasi penawaran barang antar sesama mahasiswa Universitas Indonesia tersebar di berbagai kanal terpisah (grup percakapan maupun media sosial) sehingga sulit ditemukan secara cepat.
- **Target Pengguna:**
  - **Utama:** Mahasiswa baru dan mahasiswa perantauan Universitas Indonesia yang membutuhkan perlengkapan kuliah maupun kos.
  - **Sekunder:** Mahasiswa tingkat lanjut yang ingin menyalurkan barang tidak terpakai.
  - **Tambahan:** Organisasi kemahasiswaan atau fakultas di Universitas Indonesia yang menyelenggarakan kegiatan donasi atau penggunaan kembali barang.
- **Manfaat bagi Pengguna:** Menyediakan satu platform *mobile* terpusat untuk mencari, membeli, meminjam, atau mendonasikan barang antar sesama mahasiswa Universitas Indonesia, dilengkapi pencarian berdasarkan kategori dan lokasi, informasi kontak pemilik barang (WhatsApp/LINE), pelacakan transaksi, serta sistem rating dan ulasan.

## 4. Daftar Fitur dan Modul

| No. | Modul | Entitas Utama | Operasi CRUD | Penanggung Jawab (PIC) |
|---:|---|---|---|---|
| 1 | **Autentikasi & Profil Pengguna** | `User` & `Profile` | **Create:** Registrasi akun (`@ui.ac.id` atau SSO UI)<br>**Read:** Melihat profil pengguna<br>**Update:** Mengubah data profil, nomor WhatsApp, ID LINE, dan foto<br>**Delete:** Menonaktifkan akun | Kesya Clara Dania |
| 2 | **Katalog & Daftar Barang** | `Barang` | **Create:** Mengunggah barang baru<br>**Read:** Menjelajahi katalog, mencari, menyaring, dan melihat detail barang<br>**Update:** Mengubah informasi barang (deskripsi, foto, dan status)<br>**Delete:** Menghapus daftar barang | Darrel Rifathir Arwa |
| 3 | **Kontak & Minat** | `MinatBarang` | **Create:** Menandai minat pada barang<br>**Read:** Melihat daftar minat saya dan daftar peminat barang milik penjual<br>**Update:** Tidak diperlukan (cukup *create* dan *delete*)<br>**Delete:** Membatalkan tanda minat | Faatir Wibowo Rachmad |
| 4 | **Transaksi & Pelacakan Status** | `Transaksi` | **Create:** Memulai transaksi dari daftar peminat<br>**Read:** Melihat status, riwayat transaksi, dan notifikasi<br>**Update:** Mengubah status transaksi (`menunggu` → `disetujui` → `selesai`)<br>**Delete:** Membatalkan atau menolak transaksi | James Adi Putra |
| 5 | **Rating & Ulasan** | `Review` | **Create:** Memberikan rating dan ulasan setelah transaksi selesai<br>**Read:** Melihat ulasan transaksi serta ringkasan ulasan (*Diterima*, *Diberikan*, *Menunggu*)<br>**Update:** Mengubah ulasan milik sendiri<br>**Delete:** Menghapus ulasan milik sendiri | Nurul Zakyah Ovi |

## 5. Peran dan Aktor Pengguna

### Mahasiswa (Peran Utama)
Pengguna terautentikasi (menggunakan email `@ui.ac.id` atau SSO UI) dapat:
- Mencari dan menyaring barang melalui aplikasi *mobile*.
- Mengunggah barang untuk dijual, dipinjamkan, atau didonasikan.
- Menandai minat serta menghubungi penjual melalui WhatsApp atau LINE.
- Mengajukan, menyetujui, membatalkan, dan menyelesaikan transaksi.
- Memberikan, mengubah, serta menghapus rating dan ulasan setelah transaksi selesai.

### Administrator (Admin)
Administrator sistem (melalui panel admin Django di *backend* PWS) dapat:
- Mengelola data akun pengguna aplikasi.
- Menghapus daftar barang yang melanggar ketentuan.
- Menangani laporan pelanggaran dan memantau aktivitas platform.
- Mengelola data referensi dan kategori sistem.

## 6. Alur Pengintegrasian dengan *Web Service* Aplikasi Web (PTS)
Aplikasi **Bakara Mobile** terintegrasi secara *real-time* dengan aplikasi web **Bakara** dari Proyek Tengah Semester (PTS) yang dijalankan pada Pacil Web Service (PWS) di `https://darrel-rifathir-bakara.pws.cs.ui.ac.id` menggunakan arsitektur *Client–Server* berbasis **Django REST Framework (DRF)** dengan pertukaran data berformat **JSON**.

### 1. Arsitektur dan Autentikasi Token
1. `BakaraRequest` (turunan `CookieRequest` dari `pbp_django_auth`) didaftarkan melalui `Provider`, sehingga seluruh modul berbagi status sesi yang sama.
2. **Masuk (*Login*)** mengirimkan kredensial ke `POST /api/v1/auth/token/`. Masuk melalui **SSO UI** membuka halaman autentikasi SSO di peramban, lalu menukar kode sekali pakai menjadi token autentikasi (dengan PKCE).
3. Token disimpan pada perangkat dan dikirimkan sebagai *header* `Authorization: Token <token>`. Saat pengguna keluar (*logout*), token dicabut di server dan *cache* akun dihapus dari perangkat.
4. *Build* rilis (`flutter build apk --release`) otomatis mengarah ke server PWS, sedangkan *build* *debug* mengarah ke server Django lokal.

### 2. Alur Pengambilan Data (*Read* / `HTTP GET`)
1. **Permintaan dari Flutter:** Halaman pada aplikasi *mobile* (seperti katalog barang, detail barang, daftar minat, riwayat transaksi, dan ulasan) mengirim permintaan `HTTP GET` ke *endpoint* API DRF pada server PWS melalui `request.get()`.
2. **Serialisasi di *Backend*:** *View* DRF memproses permintaan, mengambil data dari basis data terpusat di PWS, lalu mengubah objek model Django menjadi format **JSON** menggunakan DRF *Serializer*.
3. **Deserialisasi dan Tampilan UI:** Aplikasi Flutter menerima respons JSON, memetakannya ke kelas model Dart melalui metode `.fromJson()`, dan menampilkannya secara asinkron pada antarmuka pengguna.

### 3. Alur Pengiriman dan Perubahan Data (*Create, Update, Delete* / `HTTP POST, PUT, PATCH, DELETE`)
1. **Masukan Pengguna:** Pengguna mengisi formulir atau menekan aksi pada aplikasi Flutter (seperti mengunggah barang, menandai minat, memproses transaksi, atau mengirim ulasan).
2. **Pengiriman *Payload*:** Data dikemas dalam format JSON (atau *multipart* untuk unggah foto) dan dikirim ke *endpoint* DRF tujuan disertai token autentikasi untuk validasi hak akses (*permission*).
3. **Validasi dan Penyimpanan di Server:** DRF memvalidasi data melalui *Serializer*. Apabila valid, data disimpan atau diperbarui di basis data PWS, lalu server mengembalikan status HTTP (seperti `200 OK` atau `201 Created`) beserta respons JSON.
4. **Pembaruan *State* Aplikasi:** Setelah menerima respons berhasil, aplikasi Flutter memperbarui *state* tampilan sehingga perubahan langsung terlihat oleh pengguna.

### 4. Sinkronisasi Lintas Platform
Karena situs web Bakara (PTS) dan aplikasi Bakara Mobile mengakses *endpoint* serta basis data terpusat yang sama pada server PWS, setiap perubahan data yang dilakukan melalui peramban web akan langsung tersinkronisasi pada aplikasi *mobile*, begitu pun sebaliknya.

## 7. Tautan Desain Figma
https://www.figma.com/design/pU7PzvdlefcBJJkBS5NqQB/BAKARA?node-id=192-157&p=ft=03hpNDBV1vd8m9Sf-0

## 8. Tautan Rilis Aplikasi (Android APK)
- **Halaman Rilis Terbaru (GitHub Releases):** https://github.com/kelompok-7-pbp-c/bakara_mobile/releases/latest
- **Unduh Langsung APK (`v1.0.0`):** https://github.com/kelompok-7-pbp-c/bakara_mobile/releases/download/v1.0.0/bakara-mobile-v1.0.0.apk
- **Server *Backend* (PWS):** https://darrel-rifathir-bakara.pws.cs.ui.ac.id

### Cara Instalasi
1. **Pada Perangkat Android:** Unduh file `bakara-mobile-v1.0.0.apk` melalui tautan di atas, buka file APK tersebut (aktifkan izin *Install unknown apps* apabila diminta), lalu ketuk **Install**.
2. **Pada Emulator Android Studio:** Jalankan emulator Android, kemudian tarik (*drag & drop*) file `bakara-mobile-v1.0.0.apk` ke layar emulator atau jalankan perintah `adb install -r bakara-mobile-v1.0.0.apk`.

## 9. Tautan Video Promosi / Demo Aplikasi
https://youtu.be/oDfFV8czapk?si=6X7WbvV6XCGJD5Ot

## 10. *AI Disclosure*
Dokumentasi penggunaan asisten kecerdasan buatan (AI) oleh anggota tim dalam proses perancangan, pengembangan, pengujian, dan perilisan aplikasi Bakara versi *mobile*.

---

### James Adi Putra — Modul Transaksi, Tata Letak (*Layout*), & Rilis
- **Alat yang Digunakan:** Google Antigravity
- **Bagian yang Dibantu AI:** Perancangan berupa plan modul Transaksi serta Notifikasi (integrasi tombol ulasan langsung dari notifikasi), audit konsistensi Web dan Mobile, perbaikan navigasi halaman Profil.
- **Strategi *Prompt*:** Meminta pemeriksaan baris demi baris terhadap konsistensi alur Web dan Mobile, menyusun rencana perbaikan terlebih dahulu sebelum mengubah kode sendiri, lalu melakukan pengujian langsung pada emulator Android Studio.
- **Keterbatasan AI:** Beberapa masalah interaksi UI (seperti navigasi tombol kembali pada *nested navigator* tab Profil dan penyesuaian tampilan perangkat nyata) baru ditemukan melalui pengujian manual pada emulator dan perangkat Android.

### Darrel Rifathir Arwa — Modul Katalog
- **Alat yang Digunakan:** Gemini, Google Antigravity
- **Bagian yang Dibantu AI:** Perancangan *plan* pengembangan Modul Katalog (pencarian, filter, formulir unggah/edit barang *multipart*, serta integrasi API), penyusunan *bug fixing plan* dari hasil audit aplikasi Bakara (Web dan Mobile), serta migrasi *re-seeding* data katalog di PWS.
- **Strategi *Prompt*:** Menyertakan konteks berkas terkait, meminta penyusunan rencana perbaikan (*plan*) serta analisis akar masalah terlebih dahulu sebelum mengintegrasikan perubahan secara selektif, lalu memverifikasi hasilnya melalui `flutter analyze`, `flutter test`, dan pengujian langsung ke server PWS.
- **Keterbatasan AI:** Beberapa saran perbaikan terkadang belum sinkron dengan perubahan terbaru dari *branch* anggota tim lain (seperti *import* navigasi yang terlewat atau penyesuaian properti `BakaraRequest`) serta sempat mengasumsikan penggunaan `Procfile` untuk *seeding* PWS padahal proyek mengandalkan migrasi Django. Penyesuaian akhir dan validasi tetap dilakukan secara manual melalui pengujian lokal dan PWS.

### Kesya Clara Dania — Modul Autentikasi & Profil
- **Alat yang Digunakan:** Claude (Claude Code)
- **Bagian yang Dibantu AI:** Penulisan kode halaman Masuk (versi awal dan logika *login*), Daftar, Profil, dan Edit Profil; `BakaraRequest` (token dan SSO UI); *endpoint* *mobile* di Django; pengujian otomatis; serta pemeriksaan celah keamanan modul.
- **Strategi *Prompt*:** Meminta tampilan dan pesan mengikuti versi web, lalu meneruskan hasil uji coba tim dan rubrik sebagai bahan perbaikan.
- **Keterbatasan AI:** Rancangan awal memakai *cookie* dan CSRF lalu diganti token setelah uji coba tim. Kode SSO versi awal bergantung pada `SECRET_KEY` yang ada di repositori publik sehingga bisa dipalsukan; sekarang memakai kode acak yang disimpan di basis data.

### Faatir Wibowo Rachmad — Modul Minat
- **Alat yang Digunakan:** Claude (Claude Code)
- **Bagian yang Dibantu AI:**
  - *Drafting* penyesuaian tampilan halaman Minat & Kontak dengan versi web dan modul lain (tab peran, *chip* status, kolom pencarian, kartu minat, serta label dan catatan status).
  - Eksplorasi opsi perbaikan *bug* modul Minat berdasarkan hasil audit aplikasi Bakara (*error* saat *offline*, pengecekan status HTTP saat membatalkan minat, penanganan sesi kedaluwarsa 401, normalisasi nomor WhatsApp `08...` menjadi `628...`, serta pencegahan dialog ganda saat tombol ditekan berulang).
  - Pembuatan kerangka awal *unit test* dan *widget test* untuk `MinatService`, normalisasi nomor WhatsApp, dan halaman Minat & Kontak.
  - Bantuan draf kode animasi intro logo Bakara saat aplikasi dibuka dan di halaman Masuk.
  - Asistensi alur kerja Git saat sinkronisasi *branch* dengan `main` dan identifikasi *merge conflict*.
- **Strategi *Prompt*:** Menyertakan berkas audit *bug* dan tangkapan layar referensi desain yang sudah disiapkan, meminta AI menarik `main` terbaru dan membatasi perubahan hanya pada modul Minat agar modul anggota lain tidak tersentuh, lalu meninjau ulang seluruh baris kode secara manual dan memverifikasinya lewat `flutter analyze` serta `flutter test`.
- **Keterbatasan AI:**
  - *Perubahan di luar modul:* `dart format` dan `flutter pub get` sempat ikut mengubah berkas di luar modul Minat (halaman autentikasi dan berkas *plugin registrant*), sehingga saya periksa lewat `git diff` dan kembalikan secara manual sebelum *commit*.
  - *Bentrok dengan perubahan tim:* draf animasi intro sempat membuat tes milik anggota lain gagal karena layar *splash* baru dan bentrok dengan `InfoFooterLinks` di halaman Masuk dari `main`, sehingga saya sesuaikan ulang kodenya agar keduanya tetap berjalan.
  - *Perbaikan awal belum tuntas:* saran perbaikan pertama dari AI untuk *error* pada tab yang tidak aktif ternyata belum cukup ketika koneksi gagal sangat cepat; celah ini saya temukan saat menguji lewat *widget test*, lalu logikanya saya perbaiki sendiri.

### Nurul Zakyah Ovi — Modul Rating & Ulasan
- **Alat yang Digunakan:** Google Antigravity
- **Bagian yang Dibantu AI:** Perancangan planning pengerjaan modul Rating & Ulasan, penulisan code pada halaman ulasan,serta identifikasi dan penyesuaian bug selama proses pengembangan.
- **Strategi *Prompt*:** Meminta AI menyusun rencana langkah pengerjaan (planning) terlebih dahulu sebagai acuan sebelum menulis atau mengubah kode sendiri, serta meminta bantuan analisis saat menemukan bug pada alur fitur.
- **Keterbatasan AI:** Solusi perbaikan bug yang disarankan AI tidak selalu langsung tepat sasaran dan terkadang memengaruhi bagian kode lain, sehingga tetap memerlukan pengecekan serta pengujian ulang secara manual dan code yang diberikan tidak selalu sesuai  untuk menyesuaikan bagian mobile dan web.

