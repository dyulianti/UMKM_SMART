part of '../main.dart';

class LoginScreen extends StatefulWidget {
  final UmkmStore store;
  const LoginScreen({super.key, required this.store});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _loginForm = GlobalKey<FormState>();
  final _registerForm = GlobalKey<FormState>();
  final _loginIdentifier = TextEditingController();
  final _password = TextEditingController();
  final _regName = TextEditingController();
  final _regEmail = TextEditingController();
  final _regUsername = TextEditingController();
  final _regPassword = TextEditingController();
  final _regConfirm = TextEditingController();
  final _regBusinessName = TextEditingController();

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _obscureRegPassword = true;
  bool _busy = false;
  String? _errorText;

  @override
  void dispose() {
    for (final c in [
      _loginIdentifier,
      _password,
      _regName,
      _regEmail,
      _regUsername,
      _regPassword,
      _regConfirm,
      _regBusinessName,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_loginForm.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _errorText = null;
    });
    try {
      await widget.store.login(
        identifier: _loginIdentifier.text,
        password: _password.text,
      );
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _errorText = error.message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _errorText = 'Gagal masuk: $error';
        });
      }
    }
  }

  Future<void> _submitRegister() async {
    if (!_registerForm.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _errorText = null;
    });
    try {
      await widget.store.registerAccount(
        name: _regName.text,
        email: _regEmail.text,
        username: _regUsername.text,
        password: _regPassword.text,
        initialProfile: BusinessProfile(
          businessName: _regBusinessName.text.trim(),
          ownerName: _regName.text.trim(),
          category: 'Makanan & minuman',
          address: '',
          phone: '',
        ),
      );
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _errorText = error.message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _errorText = 'Gagal mendaftar: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandMark(large: true)),
                  const SizedBox(height: 16),
                  Text(
                    _isRegister
                        ? 'Buat akun untuk mengelola usaha bersama.'
                        : 'Pemilik masuk dengan email, sedangkan Kasir masuk dengan username.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  if (widget.store.users.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECEFE6),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _AuthTabButton(
                              label: 'Masuk',
                              selected: !_isRegister,
                              onTap:
                                  () => setState(() {
                                    _isRegister = false;
                                    _errorText = null;
                                  }),
                            ),
                          ),
                          Expanded(
                            child: _AuthTabButton(
                              label: 'Daftar Akun',
                              selected: _isRegister,
                              onTap:
                                  () => setState(() {
                                    _isRegister = true;
                                    _errorText = null;
                                  }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_errorText != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFBEBE8),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: _red,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _errorText!,
                                    style: const TextStyle(
                                      color: _red,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (!_isRegister)
                          Form(
                            key: _loginForm,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Selamat datang kembali',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  widget.store.profile.businessName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _muted,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Field(
                                  'Email pemilik / username kasir',
                                  controller: _loginIdentifier,
                                  hint: 'email@usaha.id atau kasir1',
                                ),
                                const Text(
                                  'Kata sandi',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _password,
                                  obscureText: _obscurePassword,
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan kata sandi',
                                    suffixIcon: IconButton(
                                      tooltip:
                                          _obscurePassword
                                              ? 'Tampilkan kata sandi'
                                              : 'Sembunyikan kata sandi',
                                      onPressed:
                                          () => setState(
                                            () =>
                                                _obscurePassword =
                                                    !_obscurePassword,
                                          ),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                  validator: requiredValidator,
                                  onFieldSubmitted: (_) => _submitLogin(),
                                ),
                                const SizedBox(height: 22),
                                FilledButton.icon(
                                  key: const ValueKey('login-submit'),
                                  onPressed: _busy ? null : _submitLogin,
                                  icon:
                                      _busy
                                          ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                          : const Icon(Icons.login_rounded),
                                  label: const Text('Masuk'),
                                ),
                              ],
                            ),
                          )
                        else
                          Form(
                            key: _registerForm,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Daftar akun pengguna',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Field(
                                  'Nama pemilik',
                                  controller: _regName,
                                  hint: 'Contoh: Budi Santoso',
                                ),
                                Field(
                                  'Email pemilik',
                                  controller: _regEmail,
                                  hint: 'nama@contoh.com',
                                  validator: (value) {
                                    final email = (value ?? '').trim();
                                    if (!isValidEmailAddress(email)) {
                                      return 'Masukkan alamat email yang valid';
                                    }
                                    return null;
                                  },
                                ),
                                Field(
                                  'Username',
                                  controller: _regUsername,
                                  hint: 'Tanpa spasi, contoh: budi',
                                  validator: (value) {
                                    final clean = (value ?? '').trim();
                                    if (clean.length < 3 ||
                                        clean.contains(' ')) {
                                      return 'Minimal 3 karakter dan tanpa spasi';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  'Kata sandi',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _regPassword,
                                  obscureText: _obscureRegPassword,
                                  decoration: InputDecoration(
                                    hintText: 'Minimal 6 karakter',
                                    suffixIcon: IconButton(
                                      onPressed:
                                          () => setState(
                                            () =>
                                                _obscureRegPassword =
                                                    !_obscureRegPassword,
                                          ),
                                      icon: Icon(
                                        _obscureRegPassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                  validator:
                                      (v) =>
                                          (v ?? '').length < 6
                                              ? 'Kata sandi minimal 6 karakter'
                                              : null,
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  'Konfirmasi kata sandi',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _regConfirm,
                                  obscureText: _obscureRegPassword,
                                  decoration: const InputDecoration(
                                    hintText: 'Ulangi kata sandi',
                                  ),
                                  validator:
                                      (v) =>
                                          v != _regPassword.text
                                              ? 'Konfirmasi kata sandi tidak cocok'
                                              : null,
                                ),
                                if (widget.store.users.isEmpty) ...[
                                  const SizedBox(height: 14),
                                  Field(
                                    'Nama usaha',
                                    controller: _regBusinessName,
                                    hint: 'Masukkan nama usaha Anda',
                                  ),
                                ],
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  key: const ValueKey('register-submit'),
                                  onPressed: _busy ? null : _submitRegister,
                                  icon: const Icon(Icons.person_add_outlined),
                                  label: const Text('Daftar & Masuk'),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Sesi masuk tersimpan di perangkat ini; kata sandi tidak disimpan dalam teks biasa. Anda tetap masuk saat membuka kembali aplikasi, sampai Anda keluar atau menghapus data aplikasi.',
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
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _AuthTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      backgroundColor: selected ? Colors.white : Colors.transparent,
      foregroundColor: selected ? _forest : _muted,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 13,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
  );
}

class UserManagementScreen extends StatelessWidget {
  final UmkmStore store;
  const UserManagementScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final canManage = store.isOwner;
      return Scaffold(
        appBar: AppBar(title: const Text('Kelola pengguna')),
        body: PageBody(
          maxWidth: 720,
          children: [
            PageHeading(
              eyebrow: 'Akses & tim usaha',
              title: 'Pengguna terdaftar.',
              subtitle:
                  'Kelola akun pemilik dan kasir yang bisa mencatat penjualan.',
              action:
                  canManage
                      ? FilledButton.icon(
                        onPressed: () => _showAddUserDialog(context, store),
                        icon: const Icon(Icons.person_add_outlined, size: 18),
                        label: const Text('Tambah pengguna'),
                      )
                      : null,
            ),
            if (!canManage)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Panel(
                  color: Color(0xFFF7F0DF),
                  child: Text(
                    'Hanya akun dengan peran Pemilik yang dapat menambah atau menghapus pengguna.',
                    style: TextStyle(fontSize: 12, color: _orange),
                  ),
                ),
              ),
            Panel(
              child: Column(
                children: [
                  for (var i = 0; i < store.users.length; i++) ...[
                    if (i > 0) const Divider(height: 20),
                    Builder(
                      builder: (context) {
                        final user = store.users[i];
                        final isCurrent = user.id == store.currentUserId;
                        return Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color:
                                    isCurrent
                                        ? _forest
                                        : const Color(0xFFEEF0E8),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                initials(user.name),
                                style: TextStyle(
                                  color: isCurrent ? _lime : _forest,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          user.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      if (isCurrent) ...[
                                        const SizedBox(width: 8),
                                        const Pill('Aktif'),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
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
                            if (canManage && !isCurrent)
                              IconButton(
                                tooltip: 'Hapus ${user.name}',
                                onPressed: () async {
                                  if (await confirm(
                                    context,
                                    title: 'Hapus pengguna?',
                                    message:
                                        'Akun ${user.name} (@${user.username}) akan dihapus dari daftar akses.',
                                    button: 'Hapus',
                                    destructive: true,
                                  )) {
                                    final deleted = store.deleteUser(user.id);
                                    if (context.mounted) {
                                      showSnack(
                                        context,
                                        deleted
                                            ? 'Pengguna dihapus'
                                            : 'Minimal harus ada 1 akun Pemilik.',
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: _red,
                                  size: 20,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> _showAddUserDialog(BuildContext context, UmkmStore store) async {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  var role = 'Kasir';
  String? errorText;

  await showDialog<void>(
    context: context,
    builder:
        (dialogContext) => StatefulBuilder(
          builder:
              (dialogContext, setDialogState) => AlertDialog(
                title: const Text('Tambah pengguna'),
                content: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SingleChildScrollView(
                    child: Form(
                      key: form,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Field(
                            'Nama lengkap',
                            controller: name,
                            hint: 'Contoh: Sinta',
                          ),
                          Field(
                            'Username',
                            controller: username,
                            hint: 'Tanpa spasi, contoh: sinta',
                            validator: (v) {
                              final clean = (v ?? '').trim();
                              if (clean.length < 3 || clean.contains(' ')) {
                                return 'Minimal 3 karakter dan tanpa spasi';
                              }
                              return null;
                            },
                          ),
                          const Text(
                            'Peran',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: role,
                            items:
                                const ['Kasir', 'Pemilik']
                                    .map(
                                      (r) => DropdownMenuItem(
                                        value: r,
                                        child: Text(r),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (v) => setDialogState(() => role = v!),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Kata sandi',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: password,
                            obscureText: true,
                            decoration: const InputDecoration(
                              hintText: 'Minimal 6 karakter',
                            ),
                            validator:
                                (v) =>
                                    (v ?? '').length < 6
                                        ? 'Minimal 6 karakter'
                                        : null,
                          ),
                          if (errorText != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              errorText!,
                              style: const TextStyle(color: _red, fontSize: 12),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (!form.currentState!.validate()) return;
                      try {
                        store.addStaffUser(
                          name: name.text,
                          username: username.text,
                          password: password.text,
                          role: role,
                        );
                        Navigator.pop(dialogContext);
                        showSnack(
                          context,
                          'Akun $role dibuat. Pilih Ganti akun untuk masuk dengan username dan kata sandi akun tersebut.',
                        );
                      } on FormatException catch (error) {
                        setDialogState(() => errorText = error.message);
                      }
                    },
                    child: const Text('Simpan'),
                  ),
                ],
              ),
        ),
  );
  name.dispose();
  username.dispose();
  password.dispose();
}
