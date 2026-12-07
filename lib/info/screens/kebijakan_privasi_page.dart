import 'package:flutter/material.dart';

import '../widgets/info_page_layout.dart';

/// Halaman Kebijakan Privasi
class KebijakanPrivasiPage extends StatefulWidget {
  const KebijakanPrivasiPage({
    super.key,
    this.onNavigateToTab,
  });

  final ValueChanged<int>? onNavigateToTab;

  @override
  State<KebijakanPrivasiPage> createState() => _KebijakanPrivasiPageState();
}

class _KebijakanPrivasiPageState extends State<KebijakanPrivasiPage> {
  final _informasiKey = GlobalKey();
  final _penggunaanKey = GlobalKey();
  final _visibilitasKey = GlobalKey();
  final _pembagianKey = GlobalKey();
  final _keamananKey = GlobalKey();
  final _mengelolaKey = GlobalKey();
  final _perubahanKontakKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return InfoPageScaffold(
      appBarTitle: 'Kebijakan Privasi',
      eyebrow: 'Informasi Bakara',
      title: 'Kebijakan Privasi',
      introParagraphs: const [
        'Di Bakara, kamu bisa menawarkan, mencari, meminjam, atau '
            'mendonasikan barang kepada sesama mahasiswa UI. Di halaman ini, '
            'kami menjelaskan informasi yang digunakan, tujuan penggunaannya, '
            'dan cara kamu mengelolanya.',
      ],
      updatedLabel: '30 Oktober 2026',
      tocTitle: 'Di halaman ini',
      tocItems: [
        InfoTocItem(
          label: 'Informasi yang kami gunakan',
          sectionKey: _informasiKey,
        ),
        InfoTocItem(
          label: 'Bagaimana informasi digunakan',
          sectionKey: _penggunaanKey,
        ),
        InfoTocItem(
          label: 'Informasi yang dapat dilihat',
          sectionKey: _visibilitasKey,
        ),
        InfoTocItem(label: 'Pembagian informasi', sectionKey: _pembagianKey),
        InfoTocItem(
          label: 'Keamanan & sesi',
          sectionKey: _keamananKey,
        ),
        InfoTocItem(label: 'Mengelola informasi', sectionKey: _mengelolaKey),
        InfoTocItem(
          label: 'Perubahan dan kontak',
          sectionKey: _perubahanKontakKey,
        ),
      ],
      sections: [
        InfoSectionCard(
          key: _informasiKey,
          title: '1. Informasi yang kami gunakan',
          children: const [
            InfoParagraph(
              'Saat kamu menggunakan Bakara, kami menggunakan informasi yang '
              'diperlukan untuk menjalankan akun dan fitur yang kamu gunakan, '
              'seperti:',
            ),
            InfoBulletItem(
              boldPrefix: 'Informasi akun, ',
              text: 'seperti username dan email UI. Jika kamu mendaftar '
                  'menggunakan email dan kata sandi, informasi tersebut '
                  'digunakan untuk mengakses akunmu.',
            ),
            InfoBulletItem(
              boldPrefix: 'Informasi dari SSO UI. ',
              text: 'Jika kamu masuk melalui SSO UI, identitas akun kampus '
                  'digunakan untuk proses login. Nama dan angkatan dapat '
                  'terisi otomatis. Pada alur Bakara saat ini, NPM digunakan '
                  'untuk mengambil informasi tahun angkatan; profil Bakara '
                  'menyimpan tahun angkatan, bukan NPM penuh.',
            ),
            InfoBulletItem(
              boldPrefix: 'Informasi profil, ',
              text: 'seperti nama lengkap, fakultas, angkatan, nomor WhatsApp, '
                  'ID LINE, dan foto profil.',
            ),
            InfoBulletItem(
              boldPrefix: 'Informasi barang ',
              text: 'yang kamu unggah, seperti nama, deskripsi, kategori, '
                  'kondisi, harga, lokasi, jenis transaksi, dan foto barang.',
            ),
            InfoBulletItem(
              boldPrefix: 'Informasi aktivitas, ',
              text: 'seperti barang yang kamu minati, status transaksi, '
                  'catatan pembeli, rating, dan ulasan.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _penggunaanKey,
          title: '2. Bagaimana informasi digunakan',
          children: const [
            InfoParagraph('Informasimu digunakan untuk membantu Bakara:'),
            InfoBulletItem(text: 'Membuat dan mengelola akunmu.'),
            InfoBulletItem(
              text: 'Menampilkan profil dan barang yang kamu unggah.',
            ),
            InfoBulletItem(
              text: 'Menghubungkan mahasiswa yang berminat dengan pemilik barang.',
            ),
            InfoBulletItem(
              text: 'Mengelola minat, transaksi, rating, dan ulasan.',
            ),
            InfoBulletItem(
              text: 'Menjaga layanan tetap berjalan dan membantu menangani '
                  'pertanyaan.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _visibilitasKey,
          title: '3. Informasi yang dapat dilihat pengguna lain',
          children: const [
            InfoParagraph(
              'Informasi barang yang kamu unggah dapat dilihat oleh pengunjung '
              'katalog. Pada tampilan detail barang, nama, foto profil, '
              'fakultas, dan angkatan pemilik barang juga dapat ditampilkan.',
            ),
            InfoParagraph(
              'Informasi kontak seperti WhatsApp dan LINE ditampilkan melalui '
              'fitur Minat & Kontak kepada pengguna yang terkait dengan barang '
              'tersebut. Nomor WhatsApp juga ditampilkan melalui alur minat '
              'Bakara.',
            ),
            InfoParagraph(
              'Sebelum mengunggah barang atau melengkapi profil, pastikan '
              'informasi yang kamu masukkan memang ingin kamu bagikan kepada '
              'pengguna Bakara.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _pembagianKey,
          title: '4. Pembagian informasi',
          children: const [
            InfoParagraph(
              'Informasi tertentu diperlukan untuk menjalankan layanan Bakara, '
              'termasuk proses login melalui SSO UI dan layanan server yang '
              'digunakan untuk mengoperasikan aplikasi.',
            ),
            InfoParagraph(
              'Pada aplikasi mobile Bakara, aset font (Inter dan Plus Jakarta '
              'Sans) dibundel secara lokal di dalam aplikasi. Jika kamu '
              'membuka tautan WhatsApp (wa.me), kamu akan berpindah ke '
              'aplikasi eksternal WhatsApp dan penggunaannya mengikuti '
              'kebijakan dari penyedianya.',
            ),
            InfoParagraph(
              'Bakara tidak menjual data pribadimu.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _keamananKey,
          title: '5. Keamanan dan penyimpanan sesi',
          children: const [
            InfoParagraph(
              'Pada aplikasi mobile Bakara, sesi login menggunakan token '
              'autentikasi DRF yang disimpan secara lokal di perangkatmu '
              'melalui SharedPreferences, serta mekanisme PKCE saat login '
              'menggunakan SSO UI agar proses autentikasi tetap aman.',
            ),
            InfoParagraph(
              'Saat kamu menekan Keluar (Logout), token dicabut di server dan '
              'dihapus dari perangkat. Kami berupaya menjaga informasi yang '
              'kamu berikan dan membatasi aksesnya sesuai kebutuhan '
              'pengelolaan Bakara.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _mengelolaKey,
          title: '6. Mengelola informasi',
          children: [
            const InfoParagraph(
              'Kamu dapat memperbarui informasi profil melalui menu Profil. '
              'Kamu juga dapat mengelola listing di Katalog serta membatalkan '
              'minat melalui menu Minat & Kontak.',
            ),
            const InfoParagraph(
              'Untuk meminta salinan, koreksi, atau penghapusan informasi '
              'akun, hubungi kami melalui email $bakaraContactEmail.',
            ),
            const InfoParagraph(
              'Informasi disimpan selama akunmu digunakan dan selama masih '
              'diperlukan untuk menjalankan layanan Bakara.',
              bottomSpacing: 6,
            ),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                InfoActionLink(
                  label: 'Buka Profil',
                  icon: Icons.person_outline_rounded,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 4),
                ),
                InfoActionLink(
                  label: 'Buka Katalog',
                  icon: Icons.shopping_bag_outlined,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 1),
                ),
                InfoActionLink(
                  label: 'Buka Minat & Kontak',
                  icon: Icons.handshake_outlined,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 3),
                ),
              ],
            ),
          ],
        ),
        InfoSectionCard(
          key: _perubahanKontakKey,
          title: '7. Perubahan dan kontak',
          highlighted: true,
          children: [
            const InfoParagraph(
              'Jika ada perubahan pada cara Bakara menggunakan informasi, '
              'versi terbaru kebijakan ini akan ditampilkan di halaman ini.',
            ),
            const InfoParagraph(
              'Kalau kamu punya pertanyaan tentang privasi atau ingin meminta '
              'perubahan atas informasi akunmu, hubungi kami melalui:',
              bottomSpacing: 4,
            ),
            InfoActionLink(
              label: bakaraContactEmail,
              icon: Icons.mail_outline_rounded,
              onTap: () => launchBakaraEmail(context),
            ),
          ],
        ),
      ],
    );
  }
}