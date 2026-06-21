// lib/screens/register_screen.dart
import 'package:flutter/material.dart';
import '../services/store.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _npm = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  final _nidn = TextEditingController();
  final _email = TextEditingController();
  final _suratTugasUrl = TextEditingController();

  String _role = 'mahasiswa';
  bool _loading = false;
  bool _hide1 = true;
  bool _hide2 = true;

  @override
  void dispose() {
    _nama.dispose();
    _npm.dispose();
    _pw.dispose();
    _pw2.dispose();
    _nidn.dispose();
    _email.dispose();
    _suratTugasUrl.dispose();
    super.dispose();
  }

  bool _isValidDriveOrUrl(String url) {
    final trimmed = url.trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;

    if (_role == 'dosen' && _suratTugasUrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap masukkan link Surat Tugas / SK Dosen.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    // username: NPM untuk mahasiswa, NIDN untuk dosen
    final String usernameToSend =
        _role == 'mahasiswa' ? _npm.text.trim() : _nidn.text.trim();

    final err = await Store.register(
      _nama.text.trim(),
      usernameToSend,
      _pw.text,
      _role,
      nidn: _role == 'dosen' ? _nidn.text.trim() : null,
      emailInstitusi: _role == 'dosen' ? _email.text.trim() : null,
      suratTugasUrl: _role == 'dosen' ? _suratTugasUrl.text.trim() : null,
    );
    setState(() => _loading = false);
    if (!mounted) return;

    if (err == null) {
      if (_role == 'dosen') {
        _showDosenPendingDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil dibuat! Silakan login.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showDosenPendingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.verified_user_outlined,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            const Text('Pendaftaran Terkirim'),
          ],
        ),
        content: const Text(
          'Akun dosen Anda sedang menunggu verifikasi oleh admin. '
          'Anda akan mendapat notifikasi setelah akun disetujui.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: Text('Mengerti',
                style:
                    TextStyle(color: Theme.of(context).colorScheme.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Buat Akun Baru',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              // Form Container
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      physics: const ClampingScrollPhysics(),
                      children: [
                        Text('Daftar', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 6),
                        Text('Lengkapi data di bawah untuk mendaftar kelas',
                            style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 24),

                        // ── 1. Daftar Sebagai (PALING ATAS) ──
                        Text('Daftar Sebagai',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontSize: 14)),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment<String>(
                                value: 'mahasiswa',
                                label: Text('Mahasiswa'),
                                icon: Icon(Icons.school_outlined),
                              ),
                              ButtonSegment<String>(
                                value: 'dosen',
                                label: Text('Dosen'),
                                icon: Icon(Icons.co_present_outlined),
                              ),
                            ],
                            selected: {_role},
                            onSelectionChanged: (Set<String> newSelection) {
                              setState(() => _role = newSelection.first);
                            },
                            style: SegmentedButton.styleFrom(
                              selectedBackgroundColor:
                                  theme.colorScheme.primary,
                              selectedForegroundColor: Colors.white,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── 2. Banner Verifikasi (hanya dosen) ──
                        if (_role == 'dosen') ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color:
                                  theme.colorScheme.primary.withOpacity(0.08),
                              border: Border.all(
                                  color: theme.colorScheme.primary
                                      .withOpacity(0.3)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.verified_user_outlined,
                                    color: theme.colorScheme.primary,
                                    size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Verifikasi Dosen Diperlukan',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      const Text(
                                        'Akun dosen memerlukan persetujuan admin sebelum dapat digunakan.',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // ── 3. Field Nama (selalu tampil) ──
                        _buildField(
                          context,
                          label: 'Nama Lengkap',
                          icon: Icons.badge_outlined,
                          ctrl: _nama,
                          hint: 'Masukkan nama lengkap',
                          validator: (v) => v!.trim().isEmpty
                              ? 'Nama lengkap wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // ── 4. Field berbeda: NPM (mahasiswa) / NIDN (dosen) ──
                        if (_role == 'mahasiswa')
                          _buildField(
                            context,
                            label: 'NPM',
                            icon: Icons.alternate_email_rounded,
                            ctrl: _npm,
                            hint: 'Tanpa spasi',
                            validator: (v) {
                              if (v!.trim().isEmpty) return 'NPM wajib diisi';
                              if (v.contains(' '))
                                return 'Tidak boleh ada spasi';
                              return null;
                            },
                          ),

                        if (_role == 'dosen') ...[
                          _buildField(
                            context,
                            label: 'Nomor Induk Dosen (NIDN)',
                            icon: Icons.school_outlined,
                            ctrl: _nidn,
                            hint: 'Masukkan NIDN',
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v!.trim().isEmpty) return 'NIDN wajib diisi';
                              if (v.trim().length < 8)
                                return 'NIDN minimal 8 digit';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Email Institusi
                          _buildField(
                            context,
                            label: 'Email Institusi',
                            icon: Icons.email_outlined,
                            ctrl: _email,
                            hint: 'contoh: nama@kaputama.ac.id',
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v!.trim().isEmpty)
                                return 'Email institusi wajib diisi';
                              if (!v.contains('@') || !v.endsWith('.ac.id')) {
                                return 'Gunakan email institusi yang valid (.ac.id)';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Info Google Drive + Field URL SK
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              border: Border.all(color: Colors.blue.shade200),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.info_outline,
                                        color: Colors.blue.shade700, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Cara mendapatkan link Google Drive:',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.blue.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  '1. Upload file ke Google Drive\n'
                                  '2. Klik kanan file → "Bagikan"\n'
                                  '3. Ubah akses ke "Siapa saja dengan link"\n'
                                  '4. Salin link & tempel di bawah',
                                  style:
                                      TextStyle(fontSize: 11, height: 1.6),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          TextFormField(
                            controller: _suratTugasUrl,
                            keyboardType: TextInputType.url,
                            decoration: InputDecoration(
                              labelText: 'Link Surat Tugas / SK Dosen',
                              hintText:
                                  'https://drive.google.com/file/d/...',
                              prefixIcon: const Icon(Icons.link_rounded),
                              suffixIcon: _suratTugasUrl.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () =>
                                          setState(() => _suratTugasUrl.clear()),
                                    )
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Link surat tugas wajib diisi';
                              }
                              if (!_isValidDriveOrUrl(v)) {
                                return 'Masukkan URL yang valid (diawali https://)';
                              }
                              return null;
                            },
                          ),
                        ],

                        const SizedBox(height: 16),

                        // ── 5. Password ──
                        _buildField(
                          context,
                          label: 'Password',
                          icon: Icons.lock_outline_rounded,
                          ctrl: _pw,
                          hide: _hide1,
                          hint: 'Min. 6 karakter',
                          suffix: IconButton(
                            icon: Icon(
                                _hide1
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 20),
                            onPressed: () =>
                                setState(() => _hide1 = !_hide1),
                          ),
                          validator: (v) {
                            if (v!.isEmpty) return 'Password wajib diisi';
                            if (v.length < 6) return 'Minimal 6 karakter';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // ── 6. Konfirmasi Password ──
                        _buildField(
                          context,
                          label: 'Konfirmasi Password',
                          icon: Icons.lock_reset_rounded,
                          ctrl: _pw2,
                          hide: _hide2,
                          hint: 'Ulangi password',
                          suffix: IconButton(
                            icon: Icon(
                                _hide2
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 20),
                            onPressed: () =>
                                setState(() => _hide2 = !_hide2),
                          ),
                          validator: (v) =>
                              v != _pw.text ? 'Password tidak cocok' : null,
                        ),
                        const SizedBox(height: 36),

                        // ── 7. Tombol Daftar ──
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _daftar,
                            child: _loading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2.5),
                                  )
                                : const Text('DAFTAR'),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── 8. Link ke Login ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Sudah punya akun? ',
                                style: theme.textTheme.bodyMedium),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Text(
                                'Masuk',
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    BuildContext context, {
    required String label,
    required IconData icon,
    required TextEditingController ctrl,
    String? hint,
    bool hide = false,
    Widget? suffix,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: hide,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
      ),
      validator: validator,
    );
  }
}