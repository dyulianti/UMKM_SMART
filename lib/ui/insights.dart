part of '../main.dart';

class AnalysisScreen extends StatefulWidget {
  final UmkmStore store;
  const AnalysisScreen({super.key, required this.store});
  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  BusinessPeriod period = BusinessPeriod.week;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final analytics = BusinessAnalytics.fromStore(store, period);
      final data = analytics.summary;
      final top =
          analytics.productPerformances
              .where((p) => p.unitsSold > 0)
              .toList();
      return PageBody(
        children: [
          PageHeading(
            eyebrow: 'Kenali potensi usahamu',
            title: 'Dari angka, jadi arah.',
            subtitle: 'Pahami performa usaha, persentase laba, dan unduh spreadsheet.',
            action: FilledButton.icon(
              onPressed:
                  () => go(
                    context,
                    ReportScreen(store: store, initialPeriod: period),
                  ),
              icon: const Icon(Icons.table_view_rounded, size: 18),
              label: const Text('Laporan & Spreadsheet'),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: PeriodPicker(
              value: period,
              onChanged: (v) => setState(() => period = v),
            ),
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder:
                (context, c) => Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final item in [
                      (
                        'Omzet',
                        rupiah(data.revenue),
                        '${data.sales.length} transaksi tercatat',
                        Icons.bar_chart_rounded,
                        _green,
                      ),
                      (
                        'Laba bersih',
                        rupiah(data.profit),
                        'Margin ${data.netMarginPercent.toStringAsFixed(1)}% dari omzet',
                        Icons.account_balance_wallet_outlined,
                        data.profit < 0 ? _red : _green,
                      ),
                      (
                        'Rata-rata transaksi',
                        rupiah(
                          data.sales.isEmpty
                              ? 0
                              : data.revenue ~/ data.sales.length,
                        ),
                        '${data.units} unit terjual',
                        Icons.shopping_bag_outlined,
                        _orange,
                      ),
                    ])
                      SizedBox(
                        width:
                            c.maxWidth >= 700
                                ? (c.maxWidth - 28) / 3
                                : c.maxWidth,
                        child: MetricCard(
                          label: item.$1,
                          value: item.$2,
                          caption: item.$3,
                          icon: item.$4,
                          color: item.$5,
                        ),
                      ),
                  ],
                ),
          ),
          const SizedBox(height: 24),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading('Tren penjualan'),
                Text(
                  period == BusinessPeriod.today
                      ? 'Grafik 7 hari untuk melihat konteks penjualan hari ini.'
                      : '${formatDate(period.start(store.clock()))} – ${formatDate(store.clock())}',
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 24),
                SalesChart(
                  sales: store.sales,
                  now: store.clock(),
                  period: period,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, c) {
              final products = Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeading('Produk paling diminati'),
                    if (top.isEmpty)
                      const EmptyView(
                        icon: Icons.emoji_events_outlined,
                        title: 'Panggung produk favoritmu',
                        message:
                            'Produk terlaris akan tampil setelah ada penjualan.',
                      ),
                    for (var i = 0; i < math.min(top.length, 5); i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Row(
                          children: [
                            Text(
                              '${i + 1}'.padLeft(2, '0'),
                              style: const TextStyle(
                                fontSize: 12,
                                color: _muted,
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (store.productById(top[i].productId)
                                case final p?) ...[
                              ProductArt(product: p, size: 39),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    top[i].name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${rupiah(top[i].revenue)} · ${top[i].revenueSharePercent.toStringAsFixed(1)}% omzet',
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Pill('${top[i].unitsSold} unit'),
                          ],
                        ),
                      ),
                  ],
                ),
              );
              final finance = Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeading('Ke mana uangmu mengalir?'),
                    MoneyRow('Omzet penjualan', data.revenue),
                    MoneyRow(
                      'Modal produk terjual (${data.costRatioPercent.toStringAsFixed(1)}%)',
                      -data.costs,
                    ),
                    MoneyRow(
                      'Biaya pengeluaran (${data.expenseRatioPercent.toStringAsFixed(1)}%)',
                      -data.spending,
                    ),
                    const Divider(),
                    MoneyRow(
                      'Laba bersih (${data.netMarginPercent.toStringAsFixed(1)}%)',
                      data.profit,
                      bold: true,
                      color: data.profit < 0 ? _red : _green,
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Laba = omzet − modal produk terjual − biaya pengeluaran.',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              );
              return c.maxWidth >= 800
                  ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: products),
                      const SizedBox(width: 20),
                      Expanded(child: finance),
                    ],
                  )
                  : Column(
                    children: [products, const SizedBox(height: 18), finance],
                  );
            },
          ),
          const SizedBox(height: 22),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading('Metode pembayaran'),
                for (final item in analytics.payments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${item.method} (${item.count} trx)',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Text(
                              '${rupiah(item.amount)} · ${item.percent.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 11,
                                color: _muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (item.percent / 100).clamp(0, 1),
                            minHeight: 6,
                            backgroundColor: _canvas,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (analytics.expenseCategories.isNotEmpty) ...[
            const SizedBox(height: 22),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeading('Persentase pengeluaran'),
                  for (final item in analytics.expenseCategories)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.category} (${item.count} catatan)',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                '${rupiah(item.amount)} · ${item.percent.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _muted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: (item.percent / 100).clamp(0, 1),
                              minHeight: 6,
                              backgroundColor: _canvas,
                              color: _orange,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          Panel(
            color: const Color(0xFFEAF0DF),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Pill('RUANG IDE', icon: Icons.auto_awesome_outlined),
                const SizedBox(height: 14),
                const Text(
                  'Produk bagus pantas dikenal.',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ubah katalogmu jadi caption, slogan, atau ide konten dengan template siap pakai.',
                  style: TextStyle(fontSize: 13, color: _muted),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => go(context, MarketingScreen(store: store)),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: const Text('Buka studio promosi'),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

String reportCsv(UmkmStore store, BusinessPeriod period) =>
    buildReportCsv(store, period);

class ReportScreen extends StatefulWidget {
  final UmkmStore store;
  final BusinessPeriod initialPeriod;
  const ReportScreen({
    super.key,
    required this.store,
    this.initialPeriod = BusinessPeriod.month,
  });
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late BusinessPeriod period = widget.initialPeriod;
  bool exporting = false;

  String _reportFileName(String ext) {
    final now = widget.store.clock();
    final dateTag =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final slug = widget.store.profile.businessName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final prefix = slug.isEmpty ? 'ruang_usaha' : slug;
    return 'laporan_${prefix}_$dateTag.$ext';
  }

  Future<void> _downloadXlsx() async {
    setState(() => exporting = true);
    try {
      final bytes = buildReportWorkbookBytes(widget.store, period);
      final saved = await saveReportFile(
        fileName: _reportFileName('xlsx'),
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (!mounted) return;
      showSnack(
        context,
        saved == null
            ? 'Penyimpanan dibatalkan'
            : 'Spreadsheet Excel berhasil diunduh: ${_reportFileName('xlsx')}',
      );
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal mengunduh spreadsheet: $error');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> _shareXlsx() async {
    setState(() => exporting = true);
    try {
      final bytes = buildReportWorkbookBytes(widget.store, period);
      final fileName = _reportFileName('xlsx');
      await shareReportFile(
        fileName: fileName,
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        subject: 'Laporan ${widget.store.profile.businessName} (${period.label})',
      );
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal membagikan spreadsheet: $error');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> _downloadCsv() async {
    setState(() => exporting = true);
    try {
      final csv = buildReportCsv(widget.store, period);
      final bytes = Uint8List.fromList(utf8.encode(csv));
      final saved = await saveReportFile(
        fileName: _reportFileName('csv'),
        bytes: bytes,
        mimeType: 'text/csv',
      );
      if (!mounted) return;
      showSnack(
        context,
        saved == null
            ? 'Penyimpanan dibatalkan'
            : 'File CSV berhasil diunduh: ${_reportFileName('csv')}',
      );
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal mengunduh CSV: $error');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final analytics = BusinessAnalytics.fromStore(widget.store, period);
      final data = analytics.summary;
      return Scaffold(
        appBar: AppBar(title: const Text('Laporan & Spreadsheet')),
        body: PageBody(
          maxWidth: 740,
          children: [
            const PageHeading(
              eyebrow: 'Terintegrasi & siap diunduh',
              title: 'Laporan usaha lengkap.',
              subtitle:
                  'Ringkasan keuangan, persentase margin, performa produk, dan histori penjualan dalam satu file spreadsheet.',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: PeriodPicker(
                value: period,
                onChanged: (v) => setState(() => period = v),
              ),
            ),
            const SizedBox(height: 22),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.store.profile.businessName,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatDate(period.start(widget.store.clock()))} – ${formatDate(widget.store.clock())}',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                  const Divider(),
                  MoneyRow('Omzet', data.revenue),
                  MoneyRow(
                    'Modal produk terjual (${data.costRatioPercent.toStringAsFixed(1)}%)',
                    -data.costs,
                  ),
                  MoneyRow(
                    'Laba kotor (${data.grossMarginPercent.toStringAsFixed(1)}%)',
                    data.grossProfit,
                  ),
                  MoneyRow(
                    'Pengeluaran (${data.expenseRatioPercent.toStringAsFixed(1)}%)',
                    -data.spending,
                  ),
                  const Divider(),
                  MoneyRow(
                    'Laba bersih (${data.netMarginPercent.toStringAsFixed(1)}%)',
                    data.profit,
                    bold: true,
                    color: data.profit < 0 ? _red : _green,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill('${data.sales.length} penjualan'),
                      Pill(
                        '${data.expenses.length} pengeluaran',
                        color: _orange,
                        background: const Color(0xFFF7F0DF),
                      ),
                      Pill(
                        'Target tercapai ${analytics.targetAchievementPercent.toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading('Persentase metode pembayaran'),
                  for (final p in analytics.payments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${p.method} (${p.count} trx)',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          Text(
                            '${rupiah(p.amount)} · ${p.percent.toStringAsFixed(1)}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('download-xlsx'),
              onPressed: exporting ? null : _downloadXlsx,
              icon: const Icon(Icons.download_rounded, size: 20),
              label: Text(
                exporting
                    ? 'Menyiapkan spreadsheet...'
                    : 'Unduh Spreadsheet (.xlsx)',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('share-xlsx'),
                    onPressed: exporting ? null : _shareXlsx,
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Bagikan / Buka (.xlsx)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('download-csv'),
                    onPressed: exporting ? null : _downloadCsv,
                    icon: const Icon(Icons.table_view_outlined, size: 18),
                    label: const Text('Unduh CSV (.csv)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed:
                        () => copyText(
                          context,
                          reportCsv(widget.store, period),
                          'Laporan CSV disalin. Tempel ke file .csv atau spreadsheet.',
                        ),
                    icon: const Icon(Icons.copy_all_outlined, size: 18),
                    label: const Text('Salin CSV'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed:
                        () => copyText(
                          context,
                          '${widget.store.profile.businessName}\n${period.label}\nOmzet: ${rupiah(data.revenue)}\nModal: ${rupiah(data.costs)} (${data.costRatioPercent.toStringAsFixed(1)}%)\nPengeluaran: ${rupiah(data.spending)} (${data.expenseRatioPercent.toStringAsFixed(1)}%)\nLaba bersih: ${rupiah(data.profit)} (Margin ${data.netMarginPercent.toStringAsFixed(1)}%)',
                          'Ringkasan laporan disalin',
                        ),
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    label: const Text('Salin ringkasan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'File .xlsx berisi 5 sheet terintegrasi: Ringkasan & Persentase, Histori Penjualan, Detail Item, Histori Pengeluaran, dan Produk & Persentase.',
              style: TextStyle(fontSize: 11, color: _muted),
            ),
          ],
        ),
      );
    },
  );
}

class MarketingScreen extends StatefulWidget {
  final UmkmStore store;
  const MarketingScreen({super.key, required this.store});
  @override
  State<MarketingScreen> createState() => _MarketingScreenState();
}

class _MarketingScreenState extends State<MarketingScreen> {
  @override
  void initState() {
    super.initState();
    widget.store.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  String? productId;
  String audience = 'Pelanggan umum',
      type = 'Caption',
      tone = 'Hangat & Ramah';
  String? result;
  int variant = 0;
  final caption = TextEditingController();
  final customPrompt = TextEditingController();
  bool includePrice = true, includeCta = true, includeHashtags = true;
  Uint8List? promoPhoto;
  String? promoPhotoName;
  String? promoPhotoMimeType;
  bool pickingPhoto = false, sharing = false;

  @override
  void dispose() {
    caption.dispose();
    customPrompt.dispose();
    widget.store.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _pickPromoPhoto({
    ImageSource source = ImageSource.gallery,
  }) async {
    setState(() => pickingPhoto = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        if (mounted) {
          showSnack(context, 'Ukuran foto promosi maksimal 8 MB.');
        }
        return;
      }
      final extension = picked.name.split('.').last.toLowerCase();
      final supportedExtension =
          ['jpg', 'jpeg', 'png', 'webp'].contains(extension)
              ? extension
              : 'jpg';
      if (!mounted) return;
      setState(() {
        promoPhoto = bytes;
        promoPhotoName =
            'promosi_${widget.store.clock().millisecondsSinceEpoch}.$supportedExtension';
        promoPhotoMimeType = switch (supportedExtension) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => 'image/jpeg',
        };
      });
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          source == ImageSource.camera
              ? 'Kamera tidak tersedia di perangkat ini. Coba pilih dari galeri.'
              : 'Gagal memilih foto promosi. Coba ulangi lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => pickingPhoto = false);
    }
  }

  void _useProductPhoto(Product product) {
    final bytes = ProductArt.decodePhoto(product.photo);
    if (bytes == null) return;
    setState(() {
      promoPhoto = bytes;
      promoPhotoName =
          'promosi_${product.id}_${widget.store.clock().millisecondsSinceEpoch}.jpg';
      promoPhotoMimeType = 'image/jpeg';
    });
    showSnack(context, 'Foto ${product.name} digunakan untuk promosi.');
  }

  Future<void> _savePromoPhoto() async {
    final photo = promoPhoto;
    if (photo == null) return;
    try {
      final saved = await saveReportFile(
        fileName: promoPhotoName ?? 'promosi_ruang_usaha.jpg',
        bytes: photo,
        mimeType: promoPhotoMimeType ?? 'image/jpeg',
      );
      if (!mounted) return;
      showSnack(
        context,
        saved == null
            ? 'Penyimpanan foto dibatalkan.'
            : 'Foto promosi berhasil disimpan.',
      );
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal menyimpan foto: $error');
    }
  }

  Future<void> _sharePromo() async {
    final photo = promoPhoto;
    final promoCaption = caption.text.trim();
    if (photo == null || promoCaption.isEmpty) {
      showSnack(context, 'Tambahkan foto dan caption sebelum membagikan.');
      return;
    }
    setState(() => sharing = true);
    try {
      await Clipboard.setData(ClipboardData(text: promoCaption));
      final shared = await shareReportFile(
        fileName: promoPhotoName ?? 'promosi_ruang_usaha.jpg',
        bytes: photo,
        mimeType: promoPhotoMimeType ?? 'image/jpeg',
        subject: 'Promosi ${widget.store.profile.businessName}',
        text: promoCaption,
      );
      if (!mounted) return;
      showSnack(
        context,
        shared
            ? 'Pilih Instagram dari lembar berbagi. Caption sudah disalin otomatis agar tinggal ditempel.'
            : 'Foto disimpan & caption disalin. Buka Instagram untuk mengunggah postingan.',
      );
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal membagikan ke Instagram: $error');
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  Future<void> _openInstagramApp() async {
    final promoCaption = caption.text.trim();
    if (promoCaption.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: promoCaption));
    }
    final opened = await launchUrl(
      Uri.parse('https://www.instagram.com/'),
      mode: LaunchMode.externalApplication,
    );
    if (!mounted) return;
    showSnack(
      context,
      opened
          ? 'Caption disalin. Silakan lanjut unggah postingan di Instagram.'
          : 'Tidak dapat membuka Instagram secara langsung.',
    );
  }

  void _generateCaption(Product? product) {
    setState(() {
      variant++;
      result = generateStudioContent(
        product: product,
        type: type,
        audience: audience,
        tone: tone,
        variant: variant,
        business: widget.store.profile.businessName,
        phone: widget.store.profile.phone,
        customInstruction: customPrompt.text,
        includePrice: includePrice,
        includeCta: includeCta,
        includeHashtags: includeHashtags,
        hasPhoto: promoPhoto != null,
      );
      caption.text = result!;
    });
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.store.productById(productId ?? '');
    final productHasPhoto =
        product != null && ProductArt.decodePhoto(product.photo) != null;
    final canGenerate =
        product != null || customPrompt.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Studio promosi')),
      body: PageBody(
        maxWidth: 760,
        children: [
          Panel(
            color: const Color(0xFFECE8F2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Pill(
                  'AI STUDIO PROMOSI',
                  color: Color(0xFF6B5380),
                  background: Color(0xFFE3DCEF),
                  icon: Icons.auto_awesome_outlined,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Foto menarik, caption tepat, siap unggah ke Instagram.',
                  style: TextStyle(
                    fontSize: 27,
                    letterSpacing: -.9,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Tambahkan foto promosi, atur gaya bahasa atau instruksi khusus sesuai keinginan, edit seperlunya, lalu bagikan langsung ke Instagram.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF6C6076)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeading('1. Foto postingan'),
                if (promoPhoto case final photo?) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      color: const Color(0xFFF3F7F3),
                      child: Image.memory(
                        photo,
                        key: const ValueKey('promo-photo-preview'),
                        height: 260,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder:
                            (_, _, _) => const SizedBox(
                              height: 120,
                              child: Center(
                                child: Text('Foto tidak dapat ditampilkan.'),
                              ),
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('promo-replace-photo'),
                        onPressed:
                            pickingPhoto
                                ? null
                                : () => _pickPromoPhoto(
                                  source: ImageSource.gallery,
                                ),
                        icon: const Icon(Icons.photo_library_outlined, size: 17),
                        label: const Text('Ganti foto'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('promo-camera-photo'),
                        onPressed:
                            pickingPhoto
                                ? null
                                : () => _pickPromoPhoto(
                                  source: ImageSource.camera,
                                ),
                        icon: const Icon(Icons.photo_camera_outlined, size: 17),
                        label: const Text('Kamera'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('promo-save-photo'),
                        onPressed: _savePromoPhoto,
                        icon: const Icon(Icons.download_outlined, size: 17),
                        label: const Text('Simpan foto'),
                      ),
                      TextButton.icon(
                        key: const ValueKey('promo-remove-photo'),
                        style: TextButton.styleFrom(foregroundColor: _red),
                        onPressed:
                            () => setState(() {
                              promoPhoto = null;
                              promoPhotoName = null;
                              promoPhotoMimeType = null;
                            }),
                        icon: const Icon(Icons.delete_outline_rounded, size: 17),
                        label: const Text('Hapus'),
                      ),
                    ],
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _canvas,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _line),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.add_a_photo_outlined,
                          size: 34,
                          color: _green,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Tambahkan foto produk atau konten promosi',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Foto akan disiapkan untuk dibagikan langsung ke Instagram.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: _muted),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              key: const ValueKey('promo-add-photo'),
                              onPressed:
                                  pickingPhoto
                                      ? null
                                      : () => _pickPromoPhoto(
                                        source: ImageSource.gallery,
                                      ),
                              icon:
                                  pickingPhoto
                                      ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                      : const Icon(
                                        Icons.photo_library_outlined,
                                        size: 17,
                                      ),
                              label: const Text('Pilih dari galeri'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('promo-camera-photo'),
                              onPressed:
                                  pickingPhoto
                                      ? null
                                      : () => _pickPromoPhoto(
                                        source: ImageSource.camera,
                                      ),
                              icon: const Icon(
                                Icons.photo_camera_outlined,
                                size: 17,
                              ),
                              label: const Text('Ambil foto'),
                            ),
                            if (productHasPhoto)
                              FilledButton.tonalIcon(
                                key: const ValueKey('promo-use-product-photo'),
                                onPressed: () => _useProductPhoto(product),
                                icon: const Icon(Icons.inventory_2_outlined, size: 17),
                                label: const Text('Pakai foto produk'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeading('2. Atur konten sesuai keinginan'),
                if (widget.store.products.isNotEmpty) ...[
                  const Text(
                    'Produk yang ingin dikenalkan (opsional jika isi instruksi khusus)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: productId,
                    isExpanded: true,
                    hint: const Text('Pilih produk dari katalog'),
                    items:
                        widget.store.products
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name),
                              ),
                            )
                            .toList(),
                    onChanged:
                        (v) => setState(() {
                          productId = v;
                        }),
                  ),
                  const SizedBox(height: 18),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Belum ada produk di katalog. Anda tetap bisa generate konten dari instruksi khusus di bawah atau tambah produk terlebih dahulu.',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ),
                LayoutBuilder(
                  builder: (context, c) {
                    final audienceField = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Target pelanggan',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: audience,
                          isExpanded: true,
                          items:
                              const [
                                    'Pelanggan umum',
                                    'Mahasiswa & anak muda',
                                    'Keluarga',
                                    'Pekerja kantoran',
                                    'Pecinta kuliner',
                                    'Pembeli online',
                                  ]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) => setState(() => audience = v!),
                        ),
                      ],
                    );
                    final toneField = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Gaya bahasa',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          key: const ValueKey('promo-tone-dropdown'),
                          initialValue: tone,
                          isExpanded: true,
                          items:
                              const [
                                    'Hangat & Ramah',
                                    'Santai & Kekinian',
                                    'Profesional & Elegan',
                                    'Promo Mendesak',
                                    'Storytelling',
                                  ]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) => setState(() => tone = v!),
                        ),
                      ],
                    );
                    return c.maxWidth >= 600
                        ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: audienceField),
                            const SizedBox(width: 14),
                            Expanded(child: toneField),
                          ],
                        )
                        : Column(
                          children: [
                            audienceField,
                            const SizedBox(height: 16),
                            toneField,
                          ],
                        );
                  },
                ),
                const SizedBox(height: 18),
                const Text(
                  'Jenis konten yang ingin dibuat',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in const [
                      'Caption',
                      'Story / Reels',
                      'Deskripsi',
                      'Ide konten',
                      'Slogan',
                      'Promosi',
                    ])
                      ChoiceChip(
                        showCheckmark: false,
                        selected: type == item,
                        label: Text(
                          item,
                          style: TextStyle(
                            fontSize: 12,
                            color: type == item ? Colors.white : _muted,
                          ),
                        ),
                        onSelected: (_) => setState(() => type = item),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Instruksi / keinginan khusus (opsional)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('promo-custom-prompt'),
                  controller: customPrompt,
                  minLines: 2,
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText:
                        'Contoh: Promo beli 2 gratis 1 weekend ini, tekankan rasa autentik, ajak pesan lewat DM Instagram',
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      selected: includePrice,
                      label: Text(
                        'Sertakan harga',
                        style: TextStyle(
                          fontSize: 12,
                          color: includePrice ? Colors.white : _muted,
                        ),
                      ),
                      selectedColor: _forest,
                      checkmarkColor: _lime,
                      onSelected: (v) => setState(() => includePrice = v),
                    ),
                    FilterChip(
                      selected: includeCta,
                      label: Text(
                        'Ajakan beli (CTA)',
                        style: TextStyle(
                          fontSize: 12,
                          color: includeCta ? Colors.white : _muted,
                        ),
                      ),
                      selectedColor: _forest,
                      checkmarkColor: _lime,
                      onSelected: (v) => setState(() => includeCta = v),
                    ),
                    FilterChip(
                      selected: includeHashtags,
                      label: Text(
                        'Hashtag Instagram',
                        style: TextStyle(
                          fontSize: 12,
                          color: includeHashtags ? Colors.white : _muted,
                        ),
                      ),
                      selectedColor: _forest,
                      checkmarkColor: _lime,
                      onSelected: (v) => setState(() => includeHashtags = v),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const ValueKey('promo-generate'),
                  onPressed:
                      !canGenerate ? null : () => _generateCaption(product),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 19),
                  label: Text(
                    result == null
                        ? 'Generate konten AI'
                        : 'Generate ulang sesuai pengaturan',
                  ),
                ),
              ],
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 22),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '3. Draf siap posting',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      Pill('$type · $tone'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('promo-caption'),
                    controller: caption,
                    minLines: 5,
                    maxLines: 12,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Caption / Teks Promosi (bisa diedit bebas)',
                      alignLabelWithHint: true,
                    ),
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${caption.text.length} / 2.200 karakter Instagram',
                      style: TextStyle(
                        fontSize: 11,
                        color: caption.text.length > 2200 ? _red : _muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              () => copyText(
                                context,
                                caption.text,
                                'Konten promosi berhasil disalin',
                              ),
                          icon: const Icon(Icons.copy_outlined, size: 17),
                          label: const Text('Salin teks'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              !canGenerate
                                  ? null
                                  : () => _generateCaption(product),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Ide lainnya'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey('promo-share-instagram'),
                    onPressed:
                        sharing || promoPhoto == null || caption.text.trim().isEmpty
                            ? null
                            : _sharePromo,
                    icon:
                        sharing
                            ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.share_rounded),
                    label: const Text('Bagikan foto & caption ke Instagram'),
                  ),
                  if (promoPhoto == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Tambahkan foto di langkah 1 terlebih dahulu untuk membagikan postingan bergambar ke Instagram.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: _orange),
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const ValueKey('promo-open-instagram'),
                    onPressed: _openInstagramApp,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Salin caption & buka Instagram'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Saat memilih Instagram di menu berbagi, caption disalin otomatis ke clipboard agar Anda tinggal menempelkannya di Instagram.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: _muted, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _hashtagToken(String raw) =>
    raw.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');

String generateStudioContent({
  Product? product,
  required String type,
  required String audience,
  required String tone,
  required int variant,
  required String business,
  String phone = '',
  String customInstruction = '',
  bool includePrice = true,
  bool includeCta = true,
  bool includeHashtags = true,
  bool hasPhoto = false,
}) {
  final subject = product?.name ?? 'menu spesial $business';
  final categoryLabel = product?.category.toLowerCase() ?? 'produk pilihan';
  final custom = customInstruction.trim();

  final toneOpenings = switch (tone) {
    'Santai & Kekinian' => [
      'Lagi cari mood booster hari ini? Kenalin $subject!',
      'Yang ditunggu-tunggu akhirnya siap dinikmati: $subject.',
      'Fix, hari ini makin asyik ditemani $subject dari $business.',
    ],
    'Profesional & Elegan' => [
      'Hadirkan kualitas terbaik di setiap momen bersama $subject dari $business.',
      'Pilihan $categoryLabel unggulan yang diracik cermat untuk Anda.',
      'Kualitas terjaga dan cita rasa istimewa dalam setiap sajian $subject.',
    ],
    'Promo Mendesak' => [
      'Jangan sampai kehabisan! $subject siap dipesan hari ini!',
      'Kesempatan spesial untuk ${audience.toLowerCase()} — nikmati $subject sekarang!',
      'Stok terbatas! Segera amankan $subject favoritmu dari $business.',
    ],
    'Storytelling' => [
      'Setiap sajian $subject di $business selalu dibuat dengan sepenuh hati.',
      'Di balik rasa istimewa $subject, ada proses penuh perhatian untukmu.',
      'Dari dapur $business untuk menemani cerita harimu bersama $subject.',
    ],
    _ => [
      'Ada yang spesial untuk harimu dari $business.',
      'Pilihan hangat yang bikin harimu lebih berkesan.',
      'Saatnya kasih jeda manis untuk diri sendiri bersama $subject.',
    ],
  };

  final opening = toneOpenings[variant % toneOpenings.length];
  final priceLine =
      includePrice && product != null
          ? 'Harga spesial: ${rupiah(product.price)} per unit.'
          : '';
  final customLine =
      custom.isNotEmpty ? 'Catatan khusus: $custom' : '';
  final contactHint =
      phone.trim().isNotEmpty ? 'atau WhatsApp $phone' : 'lewat DM Instagram';
  final ctaLine =
      includeCta
          ? switch (tone) {
            'Promo Mendesak' =>
              'Yuk pesan sekarang sebelum kehabisan $contactHint!',
            'Santai & Kekinian' =>
              'Langsung DM kami $contactHint buat cobain sekarang ya!',
            'Profesional & Elegan' =>
              'Hubungi kami $contactHint untuk informasi dan pemesanan.',
            _ =>
              'Tertarik mencoba? Pesan hari ini $contactHint ya!',
          }
          : '';

  final tags = <String>[
    if (_hashtagToken(business).isNotEmpty) '#${_hashtagToken(business)}',
    if (product != null && _hashtagToken(product.name).isNotEmpty)
      '#${_hashtagToken(product.name)}',
    if (product != null && _hashtagToken(product.category).isNotEmpty)
      '#${_hashtagToken(product.category)}',
    '#UMKMIndonesia',
    '#DukungUsahaLokal',
    if (tone == 'Promo Mendesak') '#PromoUMKM',
  ];
  final hashtagLine = includeHashtags ? tags.toSet().join(' ') : '';

  final body = switch (type) {
    'Story / Reels' => [
      '[Slide / Adegan 1] ${hasPhoto ? 'Tampilkan foto $subject close-up' : 'Buka dengan visual $subject'}: "$opening"',
      '[Slide / Adegan 2] Sorot keunggulan untuk ${audience.toLowerCase()}${custom.isNotEmpty ? ' ($custom)' : ''}.',
      if (priceLine.isNotEmpty) '[Slide / Adegan 3] $priceLine',
      if (ctaLine.isNotEmpty) '[Sticker / CTA] $ctaLine',
      if (hashtagLine.isNotEmpty) hashtagLine,
    ].where((e) => e.isNotEmpty).join('\n\n'),
    'Deskripsi' => [
      opening,
      '$subject dari $business adalah pilihan $categoryLabel yang cocok untuk ${audience.toLowerCase()}.',
      if (custom.isNotEmpty) custom,
      if (priceLine.isNotEmpty) priceLine,
      if (ctaLine.isNotEmpty) ctaLine,
      if (hashtagLine.isNotEmpty) hashtagLine,
    ].where((e) => e.isNotEmpty).join('\n\n'),
    'Ide konten' => [
      [
        'Ide Postingan Carousel / Reels untuk $subject:',
        '1. Pembuka: ${hasPhoto ? 'Gunakan foto promosi yang sudah dipilih dengan teks "$opening"' : 'Tampilkan detail produk dengan teks "$opening"'}.',
        '2. Cerita utama: Jelaskan kenapa ${audience.toLowerCase()} cocok menikmati $subject${custom.isNotEmpty ? ' dan sorot: $custom' : ''}.',
        if (priceLine.isNotEmpty) '3. Informasi harga: $priceLine',
        if (ctaLine.isNotEmpty) '4. Penutup (CTA): $ctaLine',
      ].join('\n'),
      [
        'Ide Behind The Scenes ($business):',
        '1. Perkenalkan proses pembuatan $subject.',
        '2. Tunjukkan detail kualitas produk${custom.isNotEmpty ? ' ($custom)' : ''}.',
        if (priceLine.isNotEmpty) '3. Cantumkan $priceLine',
        if (ctaLine.isNotEmpty) '4. Ajak interaksi: $ctaLine',
      ].join('\n'),
    ][variant % 2],
    'Slogan' => [
      [
        '$subject — teman terbaik di setiap jeda.',
        '$business: rasa istimewa dimulai dari $subject.',
        'Hari biasa jadi lebih berkesan bersama $subject.',
      ][variant % 3],
      if (custom.isNotEmpty) custom,
      if (hashtagLine.isNotEmpty) hashtagLine,
    ].where((e) => e.isNotEmpty).join('\n\n'),
    'Promosi' => [
      opening,
      '$subject dari $business siap menemani aktivitas ${audience.toLowerCase()}!',
      if (custom.isNotEmpty) custom,
      if (priceLine.isNotEmpty) priceLine,
      if (ctaLine.isNotEmpty) ctaLine,
      if (hashtagLine.isNotEmpty) hashtagLine,
    ].where((e) => e.isNotEmpty).join('\n\n'),
    _ => [
      opening,
      'Kenalan dengan $subject dari $business — pilihan tepat untuk ${audience.toLowerCase()}.',
      if (customLine.isNotEmpty) custom,
      if (priceLine.isNotEmpty) priceLine,
      if (ctaLine.isNotEmpty) ctaLine,
      if (hashtagLine.isNotEmpty) hashtagLine,
    ].where((e) => e.isNotEmpty).join('\n\n'),
  };
  return body;
}

String marketingCopy(
  Product p,
  String type,
  String audience,
  int variant,
  String business,
) => generateStudioContent(
  product: p,
  type: type,
  audience: audience,
  tone: 'Hangat & Ramah',
  variant: variant,
  business: business,
);
