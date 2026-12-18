// lib/features/auth/presentation/pages/login_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../shared/routes/app_routes.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/logo_daerah.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _akunCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _lihatSandi = false;

  /// Akun lama warga memakai NIK; pegawai, admin OPD, dan admin Kominfo
  /// memakai email dinas. Jalur ditentukan dari isiannya sendiri, sehingga
  /// tidak perlu lagi pilihan "masuk sebagai warga / pegawai".
  bool get _pakaiNik {
    final t = _akunCtrl.text.trim();
    return t.length == 16 && RegExp(r'^[0-9]{16}$').hasMatch(t);
  }

  @override
  void dispose() {
    _akunCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final ctrl = ref.read(loginControllerProvider.notifier);
    final berhasil = _pakaiNik
        ? await ctrl.loginNik(
            nik: _akunCtrl.text.trim(),
            password: _passCtrl.text,
          )
        : await ctrl.loginEmail(
            email: _akunCtrl.text.trim(),
            password: _passCtrl.text,
          );

    if (!mounted || berhasil) return; // sukses → redirect router
    final err = ref.read(loginControllerProvider).error;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesanError(err)),
          backgroundColor: AppTheme.merah,
        ),
      );
    }
  }

  Future<void> _masukGoogle() async {
    final berhasil =
        await ref.read(googleSignInControllerProvider.notifier).masuk();
    if (!mounted || berhasil) return; // sukses → redirect router
    final err = ref.read(googleSignInControllerProvider).error;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesanError(err)),
          backgroundColor: AppTheme.merah,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangProses = ref.watch(loginControllerProvider).isLoading ||
        ref.watch(googleSignInControllerProvider).isLoading;
    final daerah = ref.watch(daerahProvider).valueOrNull;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(
                      logoUrl: daerah?.logoUrl,
                      namaAplikasi:
                          daerah?.namaAplikasi ?? AppConstants.appName,
                      namaKabupaten:
                          daerah?.namaKabupaten ?? 'Kabupaten Bulukumba',
                    ),
                    const SizedBox(height: 28),

                    TextFormField(
                      controller: _akunCtrl,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !sedangProses,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'NIK atau email',
                        hintText: '16 digit NIK, atau email akun Anda',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return 'NIK atau email wajib diisi';
                        final angka = RegExp(r'^[0-9]+$').hasMatch(t);
                        if (angka && t.length != 16) {
                          return 'NIK harus 16 digit';
                        }
                        if (!angka && (!t.contains('@') || !t.contains('.'))) {
                          return 'Format email tidak valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _passCtrl,
                      obscureText: !_lihatSandi,
                      enabled: !sedangProses,
                      onFieldSubmitted: (_) => _masuk(),
                      decoration: InputDecoration(
                        labelText: 'Kata sandi',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _lihatSandi
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () =>
                              setState(() => _lihatSandi = !_lihatSandi),
                        ),
                      ),
                      validator: (v) => (v ?? '').isEmpty
                          ? 'Kata sandi wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton(
                      onPressed: sedangProses ? null : _masuk,
                      child: sedangProses
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Masuk'),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: const [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text('atau', style: TextStyle(color: Colors.grey)),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: sedangProses ? null : _masukGoogle,
                      icon: SvgPicture.asset(
                        'assets/icons/google_logo.svg',
                        width: 20,
                        height: 20,
                      ),
                      label: const Text('Masuk dengan Google'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Belum punya akun?'),
                        TextButton(
                          onPressed: sedangProses
                              ? null
                              : () => context.push(AppRoutes.register),
                          child: const Text('Daftar sekarang'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton(
                        onPressed: sedangProses
                            ? null
                            : () => context.push(AppRoutes.registerPegawai),
                        child: const Text(
                          'Untuk Pegawai OPD silahkan klik untuk register',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'Akun pegawai, admin OPD, dan admin Kominfo dibuatkan '
                        'oleh Diskominfo — masuk memakai email dinas.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.namaAplikasi,
    required this.namaKabupaten,
    this.logoUrl,
  });

  final String? logoUrl;
  final String namaAplikasi;
  final String namaKabupaten;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LogoDaerah(
          url: logoUrl,
          tinggi: 144,
          warnaIkon: AppTheme.primer,
        ),
        const SizedBox(height: 16),
        Text(
          namaAplikasi,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.primerTua,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          namaKabupaten,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }
}
