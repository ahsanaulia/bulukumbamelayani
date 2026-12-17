// lib/features/auth/presentation/pages/lengkapi_data_warga_screen.dart
//
// Muncul setelah masuk dengan Google untuk akun warga baru: baris
// `profiles` sudah dibuat trigger tetapi NIK masih kosong. Memaksa
// pelengkapan data kependudukan sebelum masuk ke aplikasi.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../master/data/master_models.dart';
import '../../../master/presentation/providers/master_providers.dart';
import '../providers/auth_providers.dart';

class LengkapiDataWargaScreen extends ConsumerStatefulWidget {
  const LengkapiDataWargaScreen({super.key});

  @override
  ConsumerState<LengkapiDataWargaScreen> createState() =>
      _LengkapiDataWargaScreenState();
}

class _LengkapiDataWargaScreenState
    extends ConsumerState<LengkapiDataWargaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nikCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _rtCtrl = TextEditingController();
  final _rwCtrl = TextEditingController();
  final _pekerjaanLainCtrl = TextEditingController();

  String? _jenisKelamin;
  DateTime? _tanggalLahir;
  String? _kecamatanId;
  String? _desaId;
  String? _pekerjaanId;

  @override
  void dispose() {
    _nikCtrl.dispose();
    _hpCtrl.dispose();
    _alamatCtrl.dispose();
    _rtCtrl.dispose();
    _rwCtrl.dispose();
    _pekerjaanLainCtrl.dispose();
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

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: AppTheme.merah),
    );
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final berhasil =
        await ref.read(lengkapiDataWargaControllerProvider.notifier).simpan(
              nik: _nikCtrl.text.trim(),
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

    final err = ref.read(lengkapiDataWargaControllerProvider).error;
    if (err != null) _pesan(pesanError(err));
  }

  @override
  Widget build(BuildContext context) {
    final sedangProses =
        ref.watch(lengkapiDataWargaControllerProvider).isLoading;
    final kecamatan = ref.watch(kecamatanListProvider);
    final pekerjaan = ref.watch(pekerjaanListProvider);
    final desa = _kecamatanId == null
        ? const AsyncValue<List<Desa>>.data(<Desa>[])
        : ref.watch(desaListProvider(_kecamatanId!));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lengkapi Data'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: sedangProses
                ? null
                : () => ref.read(profilProvider.notifier).logout(),
            child: const Text('Keluar'),
          ),
        ],
      ),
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
                    const Text(
                      'Satu langkah lagi — lengkapi data kependudukan Anda '
                      'agar aduan yang Anda kirim dapat diverifikasi.',
                      style: TextStyle(color: AppTheme.teksLembut),
                    ),
                    const SizedBox(height: 20),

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
                    const SizedBox(height: 20),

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
                    const SizedBox(height: 20),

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
                      ),
                    ),

                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: sedangProses ? null : _simpan,
                      child: sedangProses
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Simpan dan Lanjutkan'),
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
          key: ValueKey('$label-${adaNilai ? nilai : ''}'),
          initialValue: adaNilai ? nilai : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: ikon == null ? null : Icon(ikon),
          ),
          items: daftar
              .map((e) => DropdownMenuItem(
                    value: idDari(e),
                    child: Text(labelDari(e), overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: aktif ? onChanged : null,
          validator: validator,
        );
      },
    );
  }
}
