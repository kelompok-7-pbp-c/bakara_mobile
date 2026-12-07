import 'package:flutter/material.dart';

import '../widgets/info_page_layout.dart';

/// Halaman informasi Tentang Kami 
class TentangPage extends StatefulWidget {
  const TentangPage({
    super.key,
    this.onNavigateToTab,
  });

  final ValueChanged<int>? onNavigateToTab;

  @override
  State<TentangPage> createState() => _TentangPageState();
}

class _TentangPageState extends State<TentangPage> {
  final _mengenalKey = GlobalKey();
  final _alasanKey = GlobalKey();
  final _bisaDilakukanKey = GlobalKey();
  final _komunitasKey = GlobalKey();
  final _tujuanKey = GlobalKey();
  final _timKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return InfoPageScaffold(
      appBarTitle: 'Tentang Kami',
      eyebrow: 'Kenalan dengan Bakara',
      title: 'Tentang Kami',
      introParagraphs: const [
        'Bakara adalah platform berbagi barang untuk mahasiswa Universitas '
            'Indonesia. Di sini, kamu bisa mencari barang yang dibutuhkan atau '
            'menyalurkan barang yang masih layak pakai melalui jual-beli, '
            'pinjam-meminjam, atau donasi.',
        'Kami ingin membuat barang yang masih bermanfaat lebih mudah ditemukan '
            'oleh orang yang membutuhkannya dan semuanya dalam satu tempat '
            'untuk komunitas Universitas Indonesia.',
      ],
      ctaLabel: 'Jelajahi Katalog →',
      onCtaPressed: () => navigateToBakaraTab(context, widget.onNavigateToTab, 1),
      tocTitle: 'Di halaman ini',
      tocItems: [
        InfoTocItem(label: 'Mengenal Bakara', sectionKey: _mengenalKey),
        InfoTocItem(label: 'Mengapa Bakara hadir?', sectionKey: _alasanKey),
        InfoTocItem(
          label: 'Apa yang bisa dilakukan?',
          sectionKey: _bisaDilakukanKey,
        ),
        InfoTocItem(label: 'Komunitas kami', sectionKey: _komunitasKey),
        InfoTocItem(label: 'Tujuan kami', sectionKey: _tujuanKey),
        InfoTocItem(label: 'Tim di balik Bakara', sectionKey: _timKey),
      ],
      sections: [
        InfoSectionCard(
          key: _mengenalKey,
          title: '1. Mengenal Bakara',
          children: const [
            InfoParagraph(
              'Bakara mempertemukan mahasiswa yang sedang mencari sesuatu '
              'dengan sesama mahasiswa yang memiliki barang untuk dibagikan. '
              'Barang dapat ditawarkan untuk dijual, dipinjamkan, atau '
              'didonasikan sesuai kebutuhan dan kesepakatan penggunanya.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _alasanKey,
          title: '2. Mengapa Bakara hadir?',
          children: const [
            InfoParagraph(
              'Memulai kuliah atau tinggal di kos sering berarti perlu '
              'menyiapkan banyak barang. Di sisi lain, ada barang milik '
              'mahasiswa lain yang masih bagus tetapi sudah tidak digunakan. '
              'Informasi tentang barang-barang ini sering tersebar di berbagai '
              'tempat, sehingga tidak selalu mudah ditemukan oleh orang yang '
              'membutuhkannya.',
            ),
            InfoParagraph(
              'Bakara hadir untuk mengumpulkan informasi tersebut dalam satu '
              'platform dan memudahkan mahasiswa UI saling terhubung melalui '
              'barang yang masih punya nilai guna.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _bisaDilakukanKey,
          title: '3. Apa yang bisa dilakukan di Bakara?',
          children: const [
            InfoBulletItem(
              boldPrefix: 'Mencari barang ',
              text: 'melalui katalog dan menyaringnya berdasarkan kategori '
                  'atau jenis penawaran.',
            ),
            InfoBulletItem(
              boldPrefix: 'Berbagi barang ',
              text: 'dengan mengunggah foto serta informasi kondisi, harga '
                  'bila ada, dan lokasi pengambilan.',
            ),
            InfoBulletItem(
              boldPrefix: 'Terhubung dengan sesama mahasiswa ',
              text: 'melalui fitur Minat & Kontak, lalu mengikuti perkembangan '
                  'transaksi di Bakara.',
            ),
            InfoBulletItem(
              boldPrefix: 'Berbagi pengalaman ',
              text: 'dengan memberi rating dan ulasan setelah transaksi selesai.',
              bottomSpacing: 12,
            ),
            InfoParagraph(
              'Bakara membantu mempertemukan pengguna dan mencatat '
              'perkembangan transaksi. Komunikasi mengenai detail kesepakatan '
              'dan serah-terima barang dilakukan langsung oleh mahasiswa yang '
              'terlibat.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _komunitasKey,
          title: '4. Komunitas kami',
          children: const [
            InfoParagraph(
              'Bakara ditujukan untuk mahasiswa UI, terutama mahasiswa baru '
              'dan mahasiswa perantau yang sedang menyiapkan kebutuhan kuliah '
              'atau tempat tinggal. Bakara juga terbuka bagi mahasiswa yang '
              'ingin menjual, meminjamkan, atau mendonasikan barang yang sudah '
              'tidak digunakan.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _tujuanKey,
          title: '5. Tujuan kami',
          children: const [
            InfoParagraph(
              'Kami ingin membangun kebiasaan berbagi dan menggunakan kembali '
              'barang di lingkungan UI. Dengan memperpanjang masa guna barang, '
              'mahasiswa bisa menemukan pilihan yang sesuai kebutuhannya '
              'sekaligus mengurangi barang layak pakai yang terbuang.',
              bottomSpacing: 0,
            ),
          ],
        ),
        InfoSectionCard(
          key: _timKey,
          title: '6. Tim di balik Bakara',
          highlighted: true,
          children: [
            const InfoParagraph(
              'Bakara dikembangkan oleh Kelompok 7 PBP C Fasilkom UI, sebagai '
              'proyek pembelajaran dan sebagai upaya menghadirkan ruang '
              'berbagi barang yang bermanfaat bagi komunitas mahasiswa UI.',
            ),
            const InfoParagraph(
              'Punya pertanyaan atau masukan? Hubungi kami melalui email di bawah ini:',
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