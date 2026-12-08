import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../katalog/screens/barang_form_page.dart';
import '../../review/screens/my_reviews_page.dart';
import '../../services/bakara_request.dart';
import '../widgets/info_page_layout.dart';

/// Halaman Pusat Bantuan / FAQ 
class BantuanPage extends StatefulWidget {
  const BantuanPage({
    super.key,
    this.onNavigateToTab,
  });

  final ValueChanged<int>? onNavigateToTab;

  @override
  State<BantuanPage> createState() => _BantuanPageState();
}

class _BantuanPageState extends State<BantuanPage> {
  final _akunProfilKey = GlobalKey();
  final _katalogKey = GlobalKey();
  final _minatKontakKey = GlobalKey();
  final _transaksiKey = GlobalKey();
  final _ulasanKey = GlobalKey();
  final _hubungiKamiKey = GlobalKey();

  void _openUploadBarang() {
    final request = context.read<BakaraRequest>();
    if (request.loggedIn) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BarangFormPage()),
      );
      return;
    }
    navigateToBakaraTab(context, widget.onNavigateToTab, 4);
  }

  @override
  Widget build(BuildContext context) {
    return InfoPageScaffold(
      appBarTitle: 'Bantuan',
      eyebrow: 'Pusat Bantuan Bakara',
      title: 'Bantuan',
      introParagraphs: const [
        'Temukan panduan singkat untuk menggunakan Bakara, mulai dari mencari '
            'barang sampai menyelesaikan transaksi.',
      ],
      ctaLabel: 'Jelajahi Katalog →',
      onCtaPressed: () => navigateToBakaraTab(context, widget.onNavigateToTab, 1),
      tocTitle: 'Topik Bantuan',
      tocItems: [
        InfoTocItem(label: 'Akun & profil', sectionKey: _akunProfilKey),
        InfoTocItem(label: 'Katalog & barang', sectionKey: _katalogKey),
        InfoTocItem(label: 'Minat & Kontak', sectionKey: _minatKontakKey),
        InfoTocItem(label: 'Transaksi', sectionKey: _transaksiKey),
        InfoTocItem(label: 'Rating & ulasan', sectionKey: _ulasanKey),
        InfoTocItem(label: 'Hubungi kami', sectionKey: _hubungiKamiKey),
      ],
      sections: [
        // 1. Akun & profil
        InfoSectionCard(
          key: _akunProfilKey,
          title: '1. Akun & profil',
          children: [
            InfoFaqTile(
              question: 'Bagaimana cara masuk ke Bakara?',
              children: [
                const InfoParagraph(
                  'Masuk ke Bakara menggunakan Email UI ataupun dengan SSO UI.',
                  bottomSpacing: 6,
                ),
                InfoActionLink(
                  label: 'Ke Halaman Masuk',
                  icon: Icons.login_rounded,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 4),
                ),
              ],
            ),
            InfoFaqTile(
              question: 'Bagaimana cara melengkapi kontak saya?',
              children: [
                const InfoParagraph(
                  'Buka menu Profil dan lengkapi nama, fakultas, angkatan, '
                  'serta nomor WhatsApp. Informasi ini membantu pengguna lain '
                  'menghubungimu. ID LINE dapat ditambahkan sebagai kontak '
                  'opsional.',
                  bottomSpacing: 6,
                ),
                InfoActionLink(
                  label: 'Buka Profil',
                  icon: Icons.person_outline_rounded,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 4),
                ),
              ],
            ),
          ],
        ),

        // 2. Katalog & barang
        InfoSectionCard(
          key: _katalogKey,
          title: '2. Katalog & barang',
          children: [
            InfoFaqTile(
              question: 'Bagaimana cara mencari barang?',
              children: [
                const InfoParagraph(
                  'Buka Katalog untuk melihat barang yang tersedia. Gunakan '
                  'kolom pencarian, kategori, jenis barang, dan pengurutan '
                  'untuk menemukan barang yang kamu cari.',
                  bottomSpacing: 6,
                ),
                InfoActionLink(
                  label: 'Buka Katalog',
                  icon: Icons.shopping_bag_outlined,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 1),
                ),
              ],
            ),
            InfoFaqTile(
              question: 'Bagaimana cara menawarkan barang?',
              children: [
                const InfoParagraph(
                  'Masuk ke akunmu lalu pilih Upload Barang. Isi informasi '
                  'barang, pilih apakah barang dijual, dipinjamkan, atau '
                  'didonasikan, lalu unggah foto. Foto wajib disertakan dan '
                  'ukuran berkas maksimal 5 MB. Untuk barang yang dijual, '
                  'harga lebih dari Rp 0 juga wajib dicantumkan; barang donasi '
                  'dan pinjam tidak memerlukan harga.',
                  bottomSpacing: 6,
                ),
                InfoActionLink(
                  label: 'Upload Barang',
                  icon: Icons.add_box_outlined,
                  onTap: _openUploadBarang,
                ),
              ],
            ),
          ],
        ),

        // 3. Minat & Kontak
        InfoSectionCard(
          key: _minatKontakKey,
          title: '3. Minat & Kontak',
          children: [
            const InfoFaqTile(
              question: 'Apa yang terjadi saat saya menekan "Tandai Minat"?',
              children: [
                InfoParagraph(
                  'Minatmu akan dicatat dan barang tersebut muncul di halaman '
                  'Minat & Kontak. Menandai minat belum membuat transaksi resmi.',
                ),
                InfoParagraph(
                  'Di halaman itu kamu dapat melihat kontak yang dicantumkan '
                  'pemilik barang. Jika kontak belum tersedia, pemilik belum '
                  'menambahkannya ke profil.',
                  bottomSpacing: 0,
                ),
              ],
            ),
            InfoFaqTile(
              question: 'Bagaimana pemilik barang memilih peminat?',
              children: [
                const InfoParagraph(
                  'Peminat barangmu terlihat di bagian Peminat Barang Saya '
                  'pada halaman Minat & Kontak. Pilih satu peminat dengan '
                  'tombol Pilih & Proses untuk membuat transaksi resmi. Barang '
                  'lalu masuk ke status dalam proses.',
                  bottomSpacing: 6,
                ),
                InfoActionLink(
                  label: 'Buka Minat & Kontak',
                  icon: Icons.handshake_outlined,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 3),
                ),
              ],
            ),
            const InfoFaqTile(
              question: 'Bisakah saya membatalkan minat?',
              children: [
                InfoParagraph(
                  'Bisa. Batalkan minat melalui halaman Minat & Kontak selama '
                  'minat tersebut masih tercatat dan belum diproses menjadi '
                  'transaksi.',
                  bottomSpacing: 0,
                ),
              ],
            ),
          ],
        ),

        // 4. Transaksi
        InfoSectionCard(
          key: _transaksiKey,
          title: '4. Transaksi',
          children: [
            const InfoFaqTile(
              question: 'Apa arti status transaksi?',
              children: [
                InfoBulletItem(
                  boldPrefix: 'Menunggu: ',
                  text: 'Transaksi menunggu keputusan penjual.',
                ),
                InfoBulletItem(
                  boldPrefix: 'Disetujui: ',
                  text: 'Transaksi sedang dalam proses serah terima.',
                ),
                InfoBulletItem(
                  boldPrefix: 'Ditolak, Selesai, dan Dibatalkan: ',
                  text: 'Menandakan hasil akhir atau pembatalan transaksi.',
                  bottomSpacing: 10,
                ),
                InfoParagraph(
                  'Pada alur pemilihan peminat melalui Minat & Kontak, '
                  'transaksi resmi dibuat dengan status disetujui dan barang '
                  'masuk ke status dalam proses.',
                  bottomSpacing: 0,
                ),
              ],
            ),
            InfoFaqTile(
              question:
                  'Bagaimana cara menyelesaikan atau membatalkan transaksi?',
              children: [
                const InfoParagraph(
                  'Penjual dapat menandai transaksi yang sedang diproses '
                  'sebagai selesai dari halaman Transaksi. Pembeli atau '
                  'penjual dapat membatalkan transaksi yang masih aktif. Jika '
                  'transaksi dalam proses dibatalkan, barang akan kembali '
                  'tersedia.',
                  bottomSpacing: 6,
                ),
                InfoActionLink(
                  label: 'Buka Transaksi',
                  icon: Icons.receipt_long_outlined,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 2),
                ),
                InfoActionLink(
                  label: 'Buka Rating & Ulasan',
                  icon: Icons.star_outline_rounded,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyReviewsPage()),
                  ),
                ),
              ],
            ),
          ],
        ),

        // 5. Rating & ulasan
        InfoSectionCard(
          key: _ulasanKey,
          title: '5. Rating & ulasan',
          children: [
            InfoFaqTile(
              question: 'Kapan saya bisa memberikan ulasan?',
              children: [
                const InfoParagraph(
                  'Pembeli dapat memberikan rating dan ulasan setelah '
                  'transaksi selesai. Pantau status transaksimu melalui '
                  'halaman Transaksi.',
                  bottomSpacing: 6,
                ),
                InfoActionLink(
                  label: 'Buka Transaksi',
                  icon: Icons.receipt_long_outlined,
                  onTap: () =>
                      navigateToBakaraTab(context, widget.onNavigateToTab, 2),
                ),
              ],
            ),
          ],
        ),

        // 6. Masih butuh bantuan?
        InfoSectionCard(
          key: _hubungiKamiKey,
          title: '6. Masih butuh bantuan?',
          highlighted: true,
          children: [
            const InfoParagraph(
              'Jika pertanyaanmu belum terjawab, hubungi tim Bakara melalui '
              'email di bawah ini:',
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