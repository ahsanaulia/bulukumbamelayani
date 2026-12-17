// lib/features/auth/presentation/pages/register_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/routes/app_routes.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/logo_daerah.dart';
import '../../../master/data/master_models.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/auth_providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nikCtrl = TextEditingController();
  final _namaCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _rtCtrl = TextEditingController();
  final _rwCtrl = TextEditingController();
  final _pekerjaanLainCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _konfirmasiCtrl = TextEditingController();

  String? _jenisKelamin;
  DateTime? _tanggalLahir;
  String? _kecamatanId;
  String? _desaId;
  String? _pekerjaanId;
  bool _lihatSandi = false;
  bool _setuju = false;

  @override
  void dispose() {
    _nikCtrl.dispose();
    _namaCtrl.dispose();
    _hpCtrl.dispose();
    _alamatCtrl.dispose();
    _rtCtrl.dispose();
    _rwCtrl.dispose();
    _pekerjaanLainCtrl.dispose();
    _passCtrl.dispose();
    _konfirmasiCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggalLahir() async {
    final kini = DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir ?? DateTime(kini.year - 25),
      firstDate: DateTime(1920),
      lastDate: kini,
      helpText: 'Pilih tanggal lahir',
    );
    if (hasil != null) setState(() => _tanggalLahir = hasil);
  }

  Future<void> _daftar() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (!_setuju) {
      _pesan('Centang pernyataan kebenaran data terlebih dahulu.');
      return;
    }

    final berhasil = await ref.read(registerControllerProvider.notifier).daftar(
          nik: _nikCtrl.text.trim(),
          password: _passCtrl.text,
          namaLengkap: _namaCtrl.text.trim(),
          jenisKelamin: _jenisKelamin,
          tanggalLahir: _tanggalLahir,
          noHp: _hpCtrl.text.trim(),
          alamat: _alamatCtrl.text.trim(),
          rt: _rtCtrl.text.trim(),
          rw: _rwCtrl.text.trim(),
          kecamatanId: _kecamatanId,
          desaId: _desaId,
          pekerjaanId: _pekerjaanId,
          pekerjaanLain: _pekerjaanLainCtrl.text.trim(),
        );

    if (!mounted) return;
    if (berhasil) return; // sukses → redirect router ke beranda masyarakat

    final err = ref.read(registerControllerProvider).error;
    if (err != null) _pesan(pesanError(err));
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: AppTheme.merah),
    );
  }

  Future<void> _daftarGoogle() async {
    final berhasil =
        await ref.read(googleSignInControllerProvider.notifier).masuk();
    if (!mounted || berhasil) return; // sukses → redirect router
    final err = ref.read(googleSignInControllerProvider).error;
    if (err != null) _pesan(pesanError(err));
  }

  @override
  Widget build(BuildContext context) {
    final sedangProses = ref.watch(registerControllerProvider).isLoading ||
        ref.watch(googleSignInControllerProvider).isLoading;
    final kecamatan = ref.watch(kecamatanListProvider);
    final pekerjaan = ref.watch(pekerjaanListProvider);
    final desa = _kecamatanId == null
        ? const AsyncValue<List<Desa>>.data(<Desa>[])
        : ref.watch(desaListProvider(_kecamatanId!));

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun Masyarakat')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          LogoDaerah(
                            url: ref.watch(daerahProvider).valueOrNull?.logoUrl,
                            tinggi: 108,
                            warnaIkon: AppTheme.primer,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            ref.watch(daerahProvider).valueOrNull?.namaKabupaten ??
                                'Kabupaten Bulukumba',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.teksLembut,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    OutlinedButton.icon(
                      onPressed: sedangProses ? null : _daftarGoogle,
                      icon: SvgPicture.asset(
                        'assets/icons/google_logo.svg',
                        width: 20,
                        height: 20,
                      ),
                      label: const Text('Daftar dengan Google'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: const [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'atau isi data NIK secara manual',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const _Judul('Data Diri'),
                    TextFormField(
                      controller: _nikCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 16,
                      enabled: !sedangProses,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'NIK *',
                        hintText: '16 digit sesuai KTP',
                        prefixIcon: Icon(Icons.credit_card),
                        counterText: '',
                      ),
                      validator: (v) {
                        final nik = (v ?? '').trim();
                        if (nik.isEmpty) return 'NIK wajib diisi';
                        if (nik.length != 16) return 'NIK harus 16 digit';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _namaCtrl,
                      textCapitalization: TextCapitalization.words,
                      enabled: !sedangProses,
                      decoration: const InputDecoration(
                        labelText: 'Nama lengkap *',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v ?? '').trim().length < 3
                          ? 'Nama minimal 3 karakter'
                          : null,
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('jk-$_jenisKelamin'),
                            initialValue: _jenisKelamin,
                            decoration: const InputDecoration(
                              labelText: 'Jenis kelamin',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'L',
                                child: Text('Laki-laki'),
                              ),
                              DropdownMenuItem(
                                value: 'P',
                                child: Text('Perempuan'),
                              ),
                            ],
                            onChanged: sedangProses
                                ? null
                                : (v) => setState(() => _jenisKelamin = v),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: sedangProses ? null : _pilihTanggalLahir,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Tanggal lahir',
                                prefixIcon: Icon(Icons.event),
                              ),
                              child: Text(
                                _tanggalLahir == null
                                    ? 'Pilih'
                                    : '${_tanggalLahir!.day.toString().padLeft(2, '0')}-'
                                        '${_tanggalLahir!.month.toString().padLeft(2, '0')}-'
                                        '${_tanggalLahir!.year}',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _hpCtrl,
                      keyboardType: TextInputType.phone,
                      enabled: !sedangProses,
                      decoration: const InputDecoration(
                        labelText: 'Nomor HP / WhatsApp',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),

                    const SizedBox(height: 24),
                    const _Judul('Alamat'),

                    _DropdownAsync<Kecamatan>(
                      label: 'Kecamatan *',
                      ikon: Icons.map_outlined,
                      data: kecamatan,
                      nilai: _kecamatanId,
                      idDari: (k) => k.id,
                      labelDari: (k) => k.nama,
                      aktif: !sedangProses,
                      onChanged: (v) => setState(() {
                        _kecamatanId = v;
                        _desaId = null;
                      }),
                      validator: (v) =>
                          v == null ? 'Kecamatan wajib dipilih' : null,
                    ),
                    const SizedBox(height: 12),

                    _DropdownAsync<Desa>(
                      label: 'Desa / Kelurahan *',
                      ikon: Icons.home_work_outlined,
                      data: desa,
                      nilai: _desaId,
                      idDari: (d) => d.id,
                      labelDari: (d) => d.namaLengkap,
                      aktif: !sedangProses && _kecamatanId != null,
                      pesanKosong: _kecamatanId == null
                          ? 'Pilih kecamatan dulu'
                          : 'Belum ada data desa/kelurahan',
                      onChanged: (v) => setState(() => _desaId = v),
                      validator: (v) =>
                          v == null ? 'Desa/kelurahan wajib dipilih' : null,
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _alamatCtrl,
                      maxLines: 2,
                      enabled: !sedangProses,
                      decoration: const InputDecoration(
                        labelText: 'Alamat (dusun / jalan)',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _rtCtrl,
                            keyboardType: TextInputType.number,
                            enabled: !sedangProses,
                            decoration: const InputDecoration(labelText: 'RT'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _rwCtrl,
                            keyboardType: TextInputType.number,
                            enabled: !sedangProses,
                            decoration: const InputDecoration(labelText: 'RW'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                    const _Judul('Pekerjaan'),

                    _DropdownAsync<Pekerjaan>(
                      label: 'Pekerjaan',
                      ikon: Icons.work_outline,
                      data: pekerjaan,
                      nilai: _pekerjaanId,
                      idDari: (p) => p.id,
                      labelDari: (p) => p.nama,
                      aktif: !sedangProses,
                      onChanged: (v) => setState(() => _pekerjaanId = v),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pekerjaanLainCtrl,
                      enabled: !sedangProses,
                      decoration: const InputDecoration(
                        labelText: 'Keterangan pekerjaan (opsional)',
                        hintText: 'mis. nelayan pancing, guru honorer',
                      ),
                    ),

                    const SizedBox(height: 24),
                    const _Judul('Kata Sandi'),

                    TextFormField(
                      controller: _passCtrl,
                      obscureText: !_lihatSandi,
                      enabled: !sedangProses,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi *',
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
                      validator: (v) => (v ?? '').length < 6
                          ? 'Kata sandi minimal 6 karakter'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _konfirmasiCtrl,
                      obscureText: !_lihatSandi,
                      enabled: !sedangProses,
                      decoration: const InputDecoration(
                        labelText: 'Ulangi kata sandi *',
                        prefixIcon: Icon(Icons.lock_reset),
                      ),
                      validator: (v) => v != _passCtrl.text
                          ? 'Kata sandi tidak sama'
                          : null,
                    ),

                    const SizedBox(height: 16),
                    CheckboxListTile(
                      value: _setuju,
                      onChanged: sedangProses
                          ? null
                          : (v) => setState(() => _setuju = v ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Saya menyatakan data di atas benar dan bersedia '
                        'bertanggung jawab atas laporan yang saya kirim.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 12),

                    ElevatedButton(
                      onPressed: sedangProses ? null : _daftar,
                      child: sedangProses
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Daftar'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Sudah punya akun?'),
                        TextButton(
                          onPressed: sedangProses
                              ? null
                              : () => context.canPop()
                                  ? context.pop()
                                  : context.go(AppRoutes.login),
                          child: const Text('Masuk'),
                        ),
                      ],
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

class _Judul extends StatelessWidget {
  const _Judul(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        teks.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
          color: AppTheme.primer,
        ),
      ),
    );
  }
}

/// Dropdown yang datanya berasal dari FutureProvider.
class _DropdownAsync<T> extends StatelessWidget {
  const _DropdownAsync({
    required this.label,
    required this.data,
    required this.idDari,
    required this.labelDari,
    required this.onChanged,
    this.nilai,
    this.ikon,
    this.aktif = true,
    this.validator,
    this.pesanKosong = 'Data belum tersedia',
  });

  final String label;
  final AsyncValue<List<T>> data;
  final String Function(T) idDari;
  final String Function(T) labelDari;
  final ValueChanged<String?> onChanged;
  final String? nilai;
  final IconData? ikon;
  final bool aktif;
  final String? Function(String?)? validator;
  final String pesanKosong;

  @override
  Widget build(BuildContext context) {
    return data.when(
      loading: () => InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: ikon == null ? null : Icon(ikon),
        ),
        child: const SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (e, _) => InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: ikon == null ? null : Icon(ikon),
          errorText: 'Gagal memuat data',
        ),
        child: const Text('-'),
      ),
      data: (daftar) {
        if (daftar.isEmpty) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: ikon == null ? null : Icon(ikon),
            ),
            child: Text(
              pesanKosong,
              style: const TextStyle(color: Colors.grey),
            ),
          );
        }
        final adaNilai = daftar.any((e) => idDari(e) == nilai);
        return DropdownButtonFormField<String>(
          // key ikut nilai agar reset (mis. desa saat kecamatan diganti)
          // benar-benar mengosongkan pilihan pada FormField.
          key: ValueKey('$label-${adaNilai ? nilai : ''}'),
          initialValue: adaNilai ? nilai : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: ikon == null ? null : Icon(ikon),
          ),
          items: daftar
              .map(
                (e) => DropdownMenuItem<String>(
                  value: idDari(e),
                  child: Text(labelDari(e), overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: aktif ? onChanged : null,
          validator: validator,
        );
      },
    );
  }
}
