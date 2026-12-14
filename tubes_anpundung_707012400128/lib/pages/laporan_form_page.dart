import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/kategori_state.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/laporan_state.dart';
import '../models/kategori.dart';
import '../models/laporan.dart';
import '../models/upload_file.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';
import '../widgets/gradient_button.dart';

class LaporanFormPage extends StatefulWidget {
  final Laporan? laporan;

  const LaporanFormPage({super.key, this.laporan});

  @override
  State<LaporanFormPage> createState() => _LaporanFormPageState();
}

class _LaporanFormPageState extends State<LaporanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _lokasiController;
  late final TextEditingController _nominalController;
  late final TextEditingController _deskripsiController;

  int? _selectedKategoriId;
  late String _selectedStatus;
  UploadFile? _newBukti;
  bool _hapusBuktiLama = false;

  static const _statusOptions = [
    'Menunggu Verifikasi',
    'Diproses',
    'Selesai',
    'Ditolak',
  ];

  bool get isEdit => widget.laporan != null;

  @override
  void initState() {
    super.initState();
    _judulController = TextEditingController(text: widget.laporan?.judul ?? '');
    _lokasiController =
        TextEditingController(text: widget.laporan?.lokasi ?? '');
    _nominalController = TextEditingController(
      text: widget.laporan != null ? widget.laporan!.nominal.toString() : '',
    );
    _deskripsiController =
        TextEditingController(text: widget.laporan?.deskripsi ?? '');
    _selectedKategoriId = widget.laporan?.kategoriId;
    _selectedStatus = widget.laporan?.status ?? 'Menunggu Verifikasi';
  }

  @override
  void dispose() {
    _judulController.dispose();
    _lokasiController.dispose();
    _nominalController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pickBukti() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      if (mounted) {
        showSnack(context, 'Ukuran bukti maksimal 2 MB', isError: true);
      }
      return;
    }

    setState(() {
      _newBukti = UploadFile(name: picked.name, bytes: bytes);
      _hapusBuktiLama = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedKategoriId == null) {
      showSnack(context, 'Pilih kategori pungli terlebih dahulu', isError: true);
      return;
    }

    final token = context.read<AuthCubit>().currentToken;
    if (token == null) {
      showSnack(context, 'Silakan login terlebih dahulu', isError: true);
      return;
    }

    final nominal = int.tryParse(_nominalController.text.trim()) ?? 0;
    final laporanCubit = context.read<LaporanCubit>();

    final String? error;
    if (isEdit) {
      error = await laporanCubit.updateLaporan(
        token: token,
        id: widget.laporan!.id,
        kategoriId: _selectedKategoriId!,
        judul: _judulController.text.trim(),
        lokasi: _lokasiController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        nominal: nominal,
        status: _selectedStatus,
        bukti: _newBukti,
        hapusBukti: _hapusBuktiLama && _newBukti == null,
      );
    } else {
      error = await laporanCubit.createLaporan(
        token: token,
        kategoriId: _selectedKategoriId!,
        judul: _judulController.text.trim(),
        lokasi: _lokasiController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        nominal: nominal,
        bukti: _newBukti,
      );
    }

    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, isError: true);
      return;
    }
    await context.read<KategoriCubit>().syncKategoris();
    if (!mounted) return;
    showSnack(
      context,
      isEdit ? 'Laporan berhasil diperbarui' : 'Laporan pungli terkirim',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final kategoriState = context.watch<KategoriCubit>().state;
    final kategoris = kategoriState is KategoriLoaded
        ? kategoriState.kategoris
        : const <Kategori>[];

    if (_selectedKategoriId == null && kategoris.isNotEmpty) {
      _selectedKategoriId = kategoris.first.id;
    }

    final laporanState = context.watch<LaporanCubit>().state;
    final isSaving =
        laporanState is LaporanLoading ||
        (laporanState is LaporanLoaded && laporanState.isSyncing);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Laporan Pungli' : 'Buat Laporan Pungli'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: _selectedKategoriId,
                        decoration: const InputDecoration(
                          labelText: 'Kategori Pungli',
                          prefixIcon: Icon(
                            Icons.category_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        items: kategoris
                            .map(
                              (k) => DropdownMenuItem<int>(
                                value: k.id,
                                child: Text(k.namaKategori),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selectedKategoriId = v),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _judulController,
                        label: 'Judul Laporan',
                        icon: Icons.title_rounded,
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Judul wajib diisi' : null,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _lokasiController,
                        label: 'Lokasi Kejadian',
                        icon: Icons.location_on_outlined,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Lokasi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _nominalController,
                        label: 'Nominal Pungli (Rp)',
                        icon: Icons.payments_outlined,
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final parsed = int.tryParse((v ?? '').trim());
                          if (parsed == null || parsed < 0) {
                            return 'Masukkan nominal angka valid';
                          }
                          return null;
                        },
                      ),
                      if (isEdit) ...[
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: _statusOptions.contains(_selectedStatus)
                              ? _selectedStatus
                              : _statusOptions.first,
                          decoration: const InputDecoration(
                            labelText: 'Status Laporan',
                            prefixIcon: Icon(
                              Icons.flag_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          items: _statusOptions
                              .map(
                                (s) => DropdownMenuItem(value: s, child: Text(s)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedStatus = v);
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _deskripsiController,
                        label: 'Deskripsi / Kronologi',
                        icon: Icons.notes_rounded,
                        maxLines: 5,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Deskripsi wajib diisi'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Bukti Lampiran (opsional • JPG/PNG/PDF maks. 2 MB)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      if (_newBukti != null) ...[
                        if (isImageFile(_newBukti!.name))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                _newBukti!.bytes,
                                height: 160,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ListTile(
                          leading: const Icon(Icons.attachment_rounded),
                          title: Text(_newBukti!.name),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.danger,
                            ),
                            onPressed: () => setState(() => _newBukti = null),
                          ),
                        ),
                      ] else if (isEdit &&
                          widget.laporan!.hasBukti &&
                          !_hapusBuktiLama) ...[
                        ListTile(
                          leading: const Icon(Icons.file_present_rounded),
                          title: Text(
                            widget.laporan!.buktiName ?? 'Bukti tersimpan',
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                            ),
                            onPressed: () =>
                                setState(() => _hapusBuktiLama = true),
                          ),
                        ),
                      ],
                      OutlinedButton.icon(
                        onPressed: _pickBukti,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(
                          _newBukti != null ? 'Ganti Bukti' : 'Pilih File Bukti',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              GradientButton(
                text: isEdit ? 'Simpan Perubahan' : 'Kirim Laporan',
                icon: isEdit ? Icons.save_rounded : Icons.send_rounded,
                isLoading: isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
