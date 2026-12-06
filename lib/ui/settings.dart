part of '../main.dart';

class SettingsScreen extends StatelessWidget {
  final UmkmStore store;
  const SettingsScreen({super.key, required this.store});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder:
        (context, _) => PageBody(
          maxWidth: 920,
          children: [
            const PageHeading(
              eyebrow: 'Ruang milikmu',
              title: 'Usaha baik, berawal dari kamu.',
              subtitle: 'Atur identitas usaha, akun pengguna, dan penyimpanan.',
            ),
            if (store.currentUser case final user?) ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _forest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            initials(user.name),
                            style: const TextStyle(
                              color: _lime,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '@${user.username} · ${user.role}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('settings-switch-account'),
                          onPressed: () async {
                            if (await confirm(
                              context,
                              title: 'Ganti akun?',
                              message:
                                  'Sesi saat ini akan ditutup. Setelahnya, masuk dengan username dan kata sandi akun karyawan.',
                              button: 'Ganti akun',
                            )) {
                              await store.logout();
                            }
                          },
                          icon: const Icon(
                            Icons.switch_account_outlined,
                            size: 17,
                          ),
                          label: const Text('Ganti akun'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SettingsRow(
                      icon: Icons.group_outlined,
                      title: 'Kelola pengguna',
                      subtitle: '${store.users.length} akun terdaftar',
                      onTap:
                          () => go(context, UserManagementScreen(store: store)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: _forest,
                          borderRadius: BorderRadius.circular(21),
                        ),
                        child: const Icon(
                          Icons.storefront_outlined,
                          color: _lime,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.profile.businessName,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              store.profile.ownerName,
                              style: const TextStyle(
                                fontSize: 13,
                                color: _muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(store.profile.category),
                      Pill(
                        store.isDemo ? 'Data contoh' : 'Usaha pribadi',
                        color: _muted,
                        background: _canvas,
                      ),
                    ],
                  ),
                  const Divider(),
                  _ContactRow(
                    Icons.location_on_outlined,
                    store.profile.address,
                  ),
                  const SizedBox(height: 10),
                  _ContactRow(Icons.phone_outlined, store.profile.phone),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed:
                        () => go(context, BusinessFormScreen(store: store)),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit informasi usaha'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _QrisSettingsPanel(store: store),
            const SizedBox(height: 22),
            if (store.isDemo) ...[
              Panel(
                color: const Color(0xFFEAF0DF),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.spa_outlined, color: _green, size: 27),
                    const SizedBox(height: 15),
                    const Text(
                      'Siap menulis cerita usahamu?',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Saat ini kamu menggunakan data contoh Kafe Ayem. Buat ruang sendiri untuk memulai katalog dan transaksi dari kosong.',
                      style: TextStyle(fontSize: 13, color: _muted),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed:
                          () => go(
                            context,
                            BusinessFormScreen(store: store, startFresh: true),
                          ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Mulai usaha sendiri'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading('Biar lebih terarah'),
                  SettingsRow(
                    icon: Icons.flag_outlined,
                    title: 'Target omzet bulanan',
                    subtitle: rupiah(store.monthlyTarget),
                    onTap: () => editTarget(context, store),
                  ),
                  SettingsRow(
                    icon: Icons.description_outlined,
                    title: 'Laporan & Spreadsheet',
                    subtitle: 'Persentase laba, histori & unduh Excel/CSV',
                    onTap: () => go(context, ReportScreen(store: store)),
                  ),
                  SettingsRow(
                    icon: Icons.notifications_none_rounded,
                    title: 'Pusat perhatian',
                    subtitle:
                        '${store.lowStock.length} produk perlu dicek stoknya',
                    onTap: () => go(context, AttentionScreen(store: store)),
                  ),
                  SettingsRow(
                    icon: Icons.auto_awesome_outlined,
                    title: 'Studio promosi',
                    subtitle: 'Template konten untuk produkmu',
                    onTap: () => go(context, MarketingScreen(store: store)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _AutoResetSettingsPanel(store: store),
            const SizedBox(height: 22),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading('Penyimpanan database'),
                  SettingsRow(
                    icon: Icons.dns_outlined,
                    title: 'PHP & MySQL',
                    subtitle:
                        store.apiEndpoint.isEmpty
                            ? 'Belum terhubung · data tetap tersimpan lokal'
                            : store.apiEndpoint,
                    onTap: () => _configureDatabase(context, store),
                  ),
                  if (store.storageError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      store.storageError!,
                      style: const TextStyle(
                        color: _red,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'Server berisi satu ruang usaha bersama. Saat tersambung, data server menggantikan data lokal jika database sudah berisi data.',
                    style: TextStyle(fontSize: 12, color: _muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading('Teman perjalanan usahamu'),
                  SettingsRow(
                    icon: Icons.help_outline_rounded,
                    title: 'Panduan singkat',
                    subtitle: 'Kenali alur kerja UMKM assistant',
                    onTap: () => go(context, const GuideScreen()),
                  ),
                  SettingsRow(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang UMKM assistant',
                    subtitle:
                        'Teman mengelola produk, penjualan, dan keuangan UMKM.',
                    onTap:
                        () => showAboutDialog(
                          context: context,
                          applicationName: 'UMKM assistant',
                          applicationVersion: '2.0.3',
                          applicationIcon: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              'assets/branding/umkm-assistant.png',
                              width: 40,
                              height: 40,
                            ),
                          ),
                          children: [
                            const Text(
                              'Teman mengelola usaha: katalog produk, pencatatan penjualan, pengeluaran, analisis, dan ide promosi.',
                            ),
                          ],
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Panel(
              color: Color(0xFFEDF0E8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.devices_outlined, color: _green, size: 21),
                  SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ruang lokal, selalu dekat.',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Gunakan HTTPS dan autentikasi pengguna sebelum membuka API ke internet. API key bersama sesuai untuk pengembangan di jaringan lokal saja.',
                          style: TextStyle(fontSize: 12, color: _muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
  );
}

class _QrisSettingsPanel extends StatefulWidget {
  final UmkmStore store;
  const _QrisSettingsPanel({required this.store});

  @override
  State<_QrisSettingsPanel> createState() => _QrisSettingsPanelState();
}

class _QrisSettingsPanelState extends State<_QrisSettingsPanel> {
  bool uploading = false;

  Future<void> _pickQris() async {
    setState(() => uploading = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 600 * 1024) {
        if (mounted) showSnack(context, 'Ukuran gambar QRIS maksimal 600 KB.');
        return;
      }
      widget.store.setQrisImage(base64Encode(bytes));
      await widget.store.saved;
      if (mounted) showSnack(context, 'QRIS usaha berhasil disimpan.');
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal memilih gambar QRIS: $error');
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = ProductArt.decodePhoto(widget.store.qrisImage);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading('Kode QRIS usaha'),
          const Text(
            'Unggah foto atau gambar QRIS agar dapat ditampilkan kepada pelanggan saat checkout.',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          if (image != null) ...[
            const SizedBox(height: 14),
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  image,
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('settings-upload-qris'),
                onPressed: uploading ? null : _pickQris,
                icon:
                    uploading
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.upload_file_rounded),
                label: Text(image == null ? 'Unggah QRIS' : 'Ganti QRIS'),
              ),
              if (image != null)
                TextButton.icon(
                  key: const ValueKey('settings-remove-qris'),
                  onPressed: () async {
                    if (!await confirm(
                      context,
                      title: 'Hapus gambar QRIS?',
                      message:
                          'QRIS tidak akan tersedia saat pelanggan memilih metode ini.',
                      button: 'Hapus',
                    )) {
                      return;
                    }
                    widget.store.setQrisImage(null);
                    await widget.store.saved;
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Hapus'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Gambar disimpan bersama data usaha. Maksimal 600 KB.',
            style: TextStyle(fontSize: 11, color: _muted),
          ),
        ],
      ),
    );
  }
}

class _AutoResetSettingsPanel extends StatefulWidget {
  final UmkmStore store;
  const _AutoResetSettingsPanel({required this.store});

  @override
  State<_AutoResetSettingsPanel> createState() =>
      _AutoResetSettingsPanelState();
}

class _AutoResetSettingsPanelState extends State<_AutoResetSettingsPanel> {
  bool downloading = false;

  String _archiveFileName() {
    final date = widget.store.lastAutoResetAt ?? widget.store.clock();
    final stamp =
        '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
    return 'arsip_sebelum_reset_$stamp.xlsx';
  }

  Future<void> _downloadArchive() async {
    setState(() => downloading = true);
    try {
      final bytes = await widget.store.readAutoResetArchive();
      if (bytes == null) {
        throw StateError('Arsip otomatis belum tersedia.');
      }
      final fileName = _archiveFileName();
      final saved = await saveReportFile(
        fileName: fileName,
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (mounted) {
        showSnack(
          context,
          saved == null
              ? 'Pengunduhan arsip dibatalkan.'
              : 'Arsip spreadsheet berhasil diunduh: $fileName',
        );
      }
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal mengunduh arsip: $error');
    } finally {
      if (mounted) setState(() => downloading = false);
    }
  }

  Future<void> _changeInterval(int? months) async {
    if (months == null) return;
    if (months > 0 &&
        !await confirm(
          context,
          title: 'Aktifkan reset terjadwal?',
          message:
              'Sebelum reset, aplikasi akan menyimpan semua histori penjualan dan pengeluaran ke arsip Excel. Setelah arsip tersimpan, hanya histori penjualan dan pengeluaran yang dikosongkan. Akun, profil, produk, dan stok tetap ada. Reset berjalan saat aplikasi dibuka atau kembali aktif setelah tanggal jadwal.',
          button: 'Aktifkan',
        )) {
      setState(() {});
      return;
    }
    try {
      await widget.store.configureAutoReset(months);
      if (mounted) {
        showSnack(
          context,
          months == 0
              ? 'Reset otomatis dinonaktifkan.'
              : 'Jadwal reset otomatis berhasil disimpan.',
        );
      }
    } catch (error) {
      if (mounted) showSnack(context, 'Gagal mengatur reset otomatis: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nextReset = widget.store.nextAutoResetAt;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading('Reset dan arsip otomatis'),
          const Text(
            'Pilih jadwal arsip dan reset histori. Jika aplikasi sedang tertutup pada tanggal jadwal, proses dilakukan saat aplikasi dibuka kembali.',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          const SizedBox(height: 14),
          InputDecorator(
            decoration: const InputDecoration(labelText: 'Jadwal reset'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                key: const ValueKey('auto-reset-interval'),
                value: widget.store.autoResetMonths,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Nonaktif')),
                  DropdownMenuItem(value: 1, child: Text('Setiap bulan')),
                  DropdownMenuItem(value: 3, child: Text('Setiap 3 bulan')),
                  DropdownMenuItem(value: 6, child: Text('Setiap 6 bulan')),
                  DropdownMenuItem(value: 12, child: Text('Setiap tahun')),
                ],
                onChanged: _changeInterval,
              ),
            ),
          ),
          if (nextReset != null) ...[
            const SizedBox(height: 10),
            Text(
              'Reset berikutnya: ${formatDate(nextReset)}',
              style: const TextStyle(fontSize: 12, color: _green),
            ),
          ],
          if (widget.store.hasAutoResetArchive) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey('download-reset-archive'),
              onPressed: downloading ? null : _downloadArchive,
              icon:
                  downloading
                      ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.download_rounded),
              label: const Text('Unduh arsip reset terakhir (Excel)'),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            'Arsip disimpan sebelum penghapusan histori. Reset hanya mengosongkan penjualan dan pengeluaran; akun, profil, produk, stok, serta pengaturan tidak dihapus.',
            style: TextStyle(fontSize: 11, color: _muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

Future<void> _configureDatabase(BuildContext context, UmkmStore store) async {
  final endpoint = TextEditingController(text: store.apiEndpoint);
  final token = TextEditingController();
  var busy = false;
  String? errorText;
  await showDialog<void>(
    context: context,
    builder:
        (dialogContext) => StatefulBuilder(
          builder:
              (dialogContext, setDialogState) => AlertDialog(
                title: const Text('Sambungkan PHP & MySQL'),
                content: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: endpoint,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'URL endpoint api.php',
                          hintText: 'http://10.0.2.2/umkm_api/api.php',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: token,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'API token',
                          hintText: 'Token dari konfigurasi server PHP',
                          helperText: 'Kosongkan untuk memakai token tersimpan',
                        ),
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          errorText!,
                          style: const TextStyle(color: _red, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const Text(
                        'Pertama kali tersambung: data lokal dikirim jika database kosong; jika sudah berisi data, data server akan dimuat ke perangkat ini.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: busy ? null : () => Navigator.pop(dialogContext),
                    child: const Text('Batal'),
                  ),
                  if (store.apiEndpoint.isNotEmpty)
                    TextButton(
                      onPressed:
                          busy
                              ? null
                              : () async {
                                await store.disconnectRemote();
                                if (dialogContext.mounted) {
                                  Navigator.pop(dialogContext);
                                }
                              },
                      child: const Text('Putuskan'),
                    ),
                  FilledButton(
                    onPressed:
                        busy
                            ? null
                            : () async {
                              setDialogState(() {
                                busy = true;
                                errorText = null;
                              });
                              try {
                                await store.configureRemote(
                                  endpoint: endpoint.text,
                                  token: token.text,
                                );
                                if (dialogContext.mounted) {
                                  Navigator.pop(dialogContext);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Database PHP berhasil disambungkan dan disinkronkan.',
                                      ),
                                    ),
                                  );
                                }
                              } catch (error) {
                                setDialogState(() {
                                  busy = false;
                                  errorText = error.toString();
                                });
                              }
                            },
                    child:
                        busy
                            ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : const Text('Sambungkan & sinkronkan'),
                  ),
                ],
              ),
        ),
  );
  endpoint.dispose();
  token.dispose();
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _ContactRow(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: _muted, size: 18),
      const SizedBox(width: 10),
      Expanded(
        child: Text(text, style: const TextStyle(fontSize: 12, color: _muted)),
      ),
    ],
  );
}

class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4),
    leading: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _canvas,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: _green, size: 20),
    ),
    title: Text(
      title,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: _muted),
      ),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: _muted, size: 20),
    onTap: onTap,
  );
}

class BusinessFormScreen extends StatefulWidget {
  final UmkmStore store;
  final bool startFresh;
  const BusinessFormScreen({
    super.key,
    required this.store,
    this.startFresh = false,
  });
  @override
  State<BusinessFormScreen> createState() => _BusinessFormScreenState();
}

class _BusinessFormScreenState extends State<BusinessFormScreen> {
  final form = GlobalKey<FormState>();
  late final business = TextEditingController(
    text: widget.startFresh ? '' : widget.store.profile.businessName,
  );
  late final owner = TextEditingController(
    text: widget.startFresh ? '' : widget.store.profile.ownerName,
  );
  late final address = TextEditingController(
    text: widget.startFresh ? '' : widget.store.profile.address,
  );
  late final phone = TextEditingController(
    text: widget.startFresh ? '' : widget.store.profile.phone,
  );
  late String category =
      widget.startFresh ? 'Makanan & minuman' : widget.store.profile.category;
  @override
  void dispose() {
    for (final c in [business, owner, address, phone]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.startFresh ? 'Ruang usaha baru' : 'Informasi usaha'),
    ),
    body: PageBody(
      maxWidth: 620,
      children: [
        PageHeading(
          eyebrow: 'Kenalan dulu, yuk',
          title:
              widget.startFresh
                  ? 'Usahamu, ruangmu.'
                  : 'Identitas yang bercerita.',
          subtitle: 'Informasi ini akan muncul pada bukti penjualan.',
        ),
        Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Field(
                'Nama usaha',
                controller: business,
                hint: 'Contoh: Kedai Senja',
              ),
              Field('Nama pemilik', controller: owner, hint: 'Nama lengkapmu'),
              const Text(
                'Bidang usaha',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: category,
                items:
                    {
                          ...[
                            'Makanan & minuman',
                            'Fashion',
                            'Ritel',
                            'Jasa',
                            'Kerajinan',
                            'Lainnya',
                          ],
                          category,
                        }
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                onChanged: (v) => setState(() => category = v!),
              ),
              const SizedBox(height: 20),
              Field(
                'Alamat usaha',
                controller: address,
                hint: 'Jalan, nomor, dan kota',
                lines: 2,
              ),
              Field(
                'Nomor kontak',
                controller: phone,
                hint: '08xxxxxxxxxx',
                validator:
                    (value) =>
                        RegExp(
                              r'^[+\d][\d\s\-()]{6,18}$',
                            ).hasMatch(value?.trim() ?? '')
                            ? null
                            : 'Masukkan nomor kontak yang valid',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  final profile = BusinessProfile(
                    businessName: business.text.trim(),
                    ownerName: owner.text.trim(),
                    category: category,
                    address: address.text.trim(),
                    phone: phone.text.trim(),
                  );
                  if (widget.startFresh) {
                    if (!await confirm(
                      context,
                      title: 'Mulai dengan ruang yang bersih?',
                      message:
                          'Katalog, transaksi, dan pengeluaran contoh akan dihapus. Informasi usahamu akan digunakan untuk ruang baru.',
                      button: 'Buat ruang usaha',
                    )) {
                      return;
                    }
                    if (!context.mounted) return;
                    widget.store.startOwnBusiness(profile);
                  } else {
                    widget.store.updateProfile(profile);
                  }
                  if (context.mounted) {
                    Navigator.pop(context);
                    showSnack(
                      context,
                      widget.startFresh
                          ? 'Selamat datang di ruang usahamu!'
                          : 'Informasi usaha berhasil diperbarui',
                    );
                  }
                },
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  widget.startFresh ? 'Buat ruang usaha' : 'Simpan perubahan',
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class AttentionScreen extends StatelessWidget {
  final UmkmStore store;
  const AttentionScreen({super.key, required this.store});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder:
        (context, _) => Scaffold(
          appBar: AppBar(title: const Text('Pusat perhatian')),
          body: PageBody(
            maxWidth: 760,
            children: [
              const PageHeading(
                eyebrow: 'Selangkah lebih siap',
                title: 'Yang perlu kamu tahu.',
                subtitle: 'Pengingat langsung dari kondisi usahamu saat ini.',
              ),
              if (store.lowStock.isEmpty)
                const Panel(
                  child: EmptyView(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Semua persediaan aman.',
                    message: 'Belum ada produk yang mencapai batas minimum.',
                  ),
                ),
              for (final p in store.lowStock)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ProductArt(product: p),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    p.stock == 0
                                        ? 'Stok habis. Produk belum bisa dijual.'
                                        : 'Tersisa ${p.stock} unit · minimum ${p.minStock}',
                                    style: const TextStyle(
                                      color: _orange,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: () => restockProduct(context, store, p),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Tambah stok'),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              TargetCard(store: store),
            ],
          ),
        ),
  );
}

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Panduan singkat')),
    body: const PageBody(
      maxWidth: 720,
      children: [
        PageHeading(
          eyebrow: 'Teman di setiap langkah',
          title: 'Mulai mudah, tumbuh terarah.',
          subtitle: 'Kenali lima langkah sederhana untuk mengelola usahamu.',
        ),
        Panel(
          child: Column(
            children: [
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('01 · Kenalkan usahamu'),
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: Text(
                      'Buka tab Usaha, lalu edit informasi usaha. Jika masih memakai data contoh, pilih Mulai usaha sendiri untuk memulai katalog dan transaksi dari kosong.',
                    ),
                  ),
                ],
              ),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('02 · Isi katalog produk'),
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: Text(
                      'Tambahkan nama, kategori, harga modal, harga jual, dan stok. Atur batas stok minimum agar produk yang hampir habis muncul di Pusat perhatian.',
                    ),
                  ),
                ],
              ),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('03 · Catat penjualan'),
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: Text(
                      'Pilih satu atau beberapa produk, tentukan jumlah, lalu tinjau pesanan. Setelah menerima pembayaran, pilih metode dan simpan. Stok otomatis berkurang. Bukti penjualan bisa disalin.',
                    ),
                  ),
                ],
              ),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('04 · Rapikan pengeluaran'),
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: Text(
                      'Catat biaya operasional dan tanggalnya. Harga modal produk terjual sudah masuk perhitungan laba, jadi hindari mencatat biaya yang sama dua kali. Tambah stok hanya mengubah jumlah persediaan.',
                    ),
                  ),
                ],
              ),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('05 · Pelajari dan bertumbuh'),
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: Text(
                      'Gunakan Analisis untuk melihat tren, produk favorit, dan laba bersih. Pilih periode laporan, salin CSV, dan buat ide konten di Studio promosi. Data disimpan di perangkat ini; laporan CSV membantu menyimpan catatan di luar aplikasi.',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
