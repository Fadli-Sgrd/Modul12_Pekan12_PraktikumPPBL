import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/auth_state.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/laporan_state.dart';
import '../models/laporan.dart';
import '../utils/helpers.dart';
import 'laporan_form_page.dart';

class LaporanDetailPage extends StatelessWidget {
  final Laporan laporan;

  const LaporanDetailPage({super.key, required this.laporan});

  Future<void> _openBukti(BuildContext context, String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      showSnack(context, 'Tidak bisa membuka bukti lampiran', isError: true);
    }
  }

  Future<void> _deleteLaporan(
    BuildContext context,
    Laporan current,
    String token,
  ) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Hapus Laporan?',
      message: '"${current.judul}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
    );
    if (!confirmed || !context.mounted) return;

    final err = await context.read<LaporanCubit>().deleteLaporan(
          token: token,
          id: current.id,
        );
    if (!context.mounted) return;
    if (err != null) {
      showSnack(context, err, isError: true);
      return;
    }
    await context.read<KategoriCubit>().syncKategoris();
    if (!context.mounted) return;
    showSnack(context, 'Laporan berhasil dihapus');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.textDark;

    return BlocBuilder<LaporanCubit, LaporanState>(
      builder: (context, laporanState) {
        final items = laporanState is LaporanLoaded
            ? laporanState.laporans
            : const <Laporan>[];
        final current = items.firstWhere(
          (item) => item.id == laporan.id,
          orElse: () => laporan,
        );

        final authState = context.watch<AuthCubit>().state;
        final token = authState is AuthAuthenticated ? authState.token : null;
        final isMine =
            authState is AuthAuthenticated && authState.user.id == current.userId;

        return Scaffold(
          appBar: AppBar(
            title: Text('Laporan #${current.id}'),
            actions: [
              if (isMine && token != null) ...[
                IconButton(
                  tooltip: 'Ubah Laporan',
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LaporanFormPage(laporan: current),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus Laporan',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _deleteLaporan(context, current, token),
                ),
              ],
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => context.read<LaporanCubit>().syncLaporans(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _Pill(
                              label: current.status,
                              color: AppColors.primary,
                            ),
                            if (current.kategori != null)
                              _Pill(
                                label: current.kategori!.namaKategori,
                                color: AppColors.accent,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          current.judul,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MetaRow(
                          icon: Icons.payments_outlined,
                          label: 'Nominal Pungli',
                          value: formatRupiah(current.nominal),
                          valueColor: AppColors.danger,
                        ),
                        _MetaRow(
                          icon: Icons.location_on_outlined,
                          label: 'Lokasi',
                          value: current.lokasi,
                        ),
                        _MetaRow(
                          icon: Icons.person_outline_rounded,
                          label: 'Pelapor',
                          value: current.user?.name ?? 'User #${current.userId}',
                        ),
                        _MetaRow(
                          icon: Icons.schedule_rounded,
                          label: 'Dilaporkan',
                          value: formatDate(current.createdAt),
                        ),
                        const Divider(height: 24),
                        Text(
                          'Kronologi Kejadian',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          current.deskripsi,
                          style: TextStyle(height: 1.6, color: textColor),
                        ),
                      ],
                    ),
                  ),
                ),
                if (current.hasBukti) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Bukti Lampiran',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (isImageFile(
                            current.buktiName ?? current.buktiUrl,
                          ))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  current.buktiUrl!,
                                  height: 220,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const SizedBox(
                                    height: 100,
                                    child: Center(
                                      child: Icon(
                                        Icons.broken_image_rounded,
                                        color: AppColors.textMuted,
                                        size: 40,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _openBukti(context, current.buktiUrl!),
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: Text(
                              current.buktiName ?? 'Buka Bukti Lampiran',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 8),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor ??
                    (isDark ? AppColors.darkText : AppColors.textDark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
