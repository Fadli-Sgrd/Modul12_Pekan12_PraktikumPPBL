import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/auth_state.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/kategori_state.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/laporan_state.dart';
import '../models/kategori.dart';
import '../models/user.dart';
import '../utils/helpers.dart';
import '../widgets/info_view.dart';
import '../widgets/laporan_card.dart';
import '../widgets/sync_status_bar.dart';
import 'laporan_detail_page.dart';
import 'laporan_form_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0;

  void _openLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _openLaporanForm(AuthState authState) {
    if (authState is! AuthAuthenticated) {
      _openLogin();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LaporanFormPage()),
    );
  }

  Future<void> _showKategoriDialog(String token, {Kategori? kategori}) async {
    final namaController = TextEditingController(text: kategori?.namaKategori);
    final deskripsiController = TextEditingController(text: kategori?.deskripsi);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(kategori == null ? 'Tambah Kategori Pungli' : 'Ubah Kategori Pungli'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaController,
              decoration: const InputDecoration(labelText: 'Nama Kategori'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: deskripsiController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (opsional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      namaController.dispose();
      deskripsiController.dispose();
      return;
    }
    final nama = namaController.text.trim();
    if (nama.isEmpty) {
      namaController.dispose();
      deskripsiController.dispose();
      showSnack(context, 'Nama kategori wajib diisi', isError: true);
      return;
    }

    final deskripsi = deskripsiController.text.trim().isEmpty
        ? null
        : deskripsiController.text.trim();
    namaController.dispose();
    deskripsiController.dispose();
    final cubit = context.read<KategoriCubit>();
    final err = kategori == null
        ? await cubit.createKategori(
            token: token,
            namaKategori: nama,
            deskripsi: deskripsi,
          )
        : await cubit.updateKategori(
            token: token,
            id: kategori.id,
            namaKategori: nama,
            deskripsi: deskripsi,
          );
    if (!mounted) return;
    if (err != null) {
      showSnack(context, err, isError: true);
    } else {
      showSnack(context, kategori == null
          ? 'Kategori berhasil ditambahkan'
          : 'Kategori berhasil diperbarui');
    }
  }

  void _showProfileSheet(User user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.primary,
              child: Text(
                user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.name,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.darkText : AppColors.textDark,
              ),
            ),
            Text(user.email, style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  context.read<AuthCubit>().logout();
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _syncAll() async {
    await Future.wait([
      context.read<KategoriCubit>().syncKategoris(),
      context.read<LaporanCubit>().syncLaporans(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final kategoriState = context.watch<KategoriCubit>().state;
    final laporanState = context.watch<LaporanCubit>().state;

    final User? user = authState is AuthAuthenticated ? authState.user : null;
    final String? token =
        authState is AuthAuthenticated ? authState.token : null;

    final kategoris = kategoriState is KategoriLoaded
        ? kategoriState.kategoris
        : const <Kategori>[];
    final laporans =
        laporanState is LaporanLoaded ? laporanState.laporans : const [];

    final DateTime? lastSync = laporanState is LaporanLoaded
        ? laporanState.lastSync
        : (kategoriState is KategoriLoaded ? kategoriState.lastSync : null);
    final isSyncing =
        (laporanState is LaporanLoaded && laporanState.isSyncing) ||
        (kategoriState is KategoriLoaded && kategoriState.isSyncing);

    return Scaffold(
      floatingActionButton: _tabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openLaporanForm(authState),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Buat Laporan'),
            )
          : (token != null
              ? FloatingActionButton.extended(
                  onPressed: () => _showKategoriDialog(token),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah Kategori'),
                )
              : null),
      body: Column(
        children: [
          _buildHeader(context, user, laporans.length, kategoris.length),
          SyncStatusBar(
            lastSync: lastSync,
            isSyncing: isSyncing,
            onSyncTap: _syncAll,
          ),
          Expanded(
            child: _tabIndex == 0
                ? _buildLaporanTab(context, authState, kategoriState, laporanState)
                : _buildKategoriTab(context, authState, kategoriState),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.report_outlined),
            selectedIcon: Icon(Icons.report_rounded),
            label: 'Laporan Pungli',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category_rounded),
            label: 'Kategori Pungli',
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    User? user,
    int totalLaporan,
    int totalKategori,
  ) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPadding + 16, 20, 22),
      decoration: const BoxDecoration(
        gradient: AppColors.mainGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user == null ? 'Halo, Tamu 👋' : 'Halo, ${user.name} 👋',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Anpundung Bandung • Anti-Pungli',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (user == null)
                ElevatedButton.icon(
                  onPressed: _openLogin,
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: const Text('Login'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                  ),
                )
              else
                IconButton(
                  tooltip: 'Profil',
                  onPressed: () => _showProfileSheet(user),
                  icon: const Icon(
                    Icons.account_circle_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeaderStat(
                  label: 'Total Laporan',
                  value: '$totalLaporan',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeaderStat(
                  label: 'Kategori Pungli',
                  value: '$totalKategori',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLaporanTab(
    BuildContext context,
    AuthState authState,
    KategoriState kategoriState,
    LaporanState laporanState,
  ) {
    final kategoris = kategoriState is KategoriLoaded
        ? kategoriState.kategoris
        : const <Kategori>[];
    final activeKategoriId = context.read<LaporanCubit>().activeKategoriId;
    final userId = authState is AuthAuthenticated ? authState.user.id : null;

    if (laporanState is LaporanLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (laporanState is LaporanError) {
      return InfoView(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat laporan',
        subtitle: laporanState.message,
        buttonText: 'Coba Lagi',
        onPressed: _syncAll,
      );
    }

    final laporans =
        laporanState is LaporanLoaded ? laporanState.laporans : const [];

    return RefreshIndicator(
      onRefresh: () => context.read<LaporanCubit>().syncLaporans(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (kategoris.isNotEmpty) ...[
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('Semua'),
                      selected: activeKategoriId == null,
                      onSelected: (_) =>
                          context.read<LaporanCubit>().loadLaporans(),
                    ),
                  ),
                  ...kategoris.map(
                    (k) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(k.namaKategori),
                        selected: activeKategoriId == k.id,
                        onSelected: (_) => context
                            .read<LaporanCubit>()
                            .loadLaporans(kategoriId: k.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (laporans.isEmpty)
            const InfoView(
              icon: Icons.report_off_outlined,
              title: 'Belum ada laporan pungli',
              subtitle: 'Tarik layar ke bawah atau buat laporan baru.',
            )
          else
            ...laporans.map(
              (laporan) => LaporanCard(
                laporan: laporan,
                isMine: userId != null && laporan.userId == userId,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LaporanDetailPage(laporan: laporan),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKategoriTab(
    BuildContext context,
    AuthState authState,
    KategoriState kategoriState,
  ) {
    final token = authState is AuthAuthenticated ? authState.token : null;

    if (kategoriState is KategoriLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (kategoriState is KategoriError) {
      return InfoView(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat kategori',
        subtitle: kategoriState.message,
        buttonText: 'Coba Lagi',
        onPressed: () => context.read<KategoriCubit>().loadKategoris(),
      );
    }

    final kategoris = kategoriState is KategoriLoaded
        ? kategoriState.kategoris
        : const <Kategori>[];

    if (kategoris.isEmpty) {
      return const InfoView(
        icon: Icons.category_outlined,
        title: 'Belum ada kategori',
        subtitle: 'Data kategori pungli akan tampil setelah sinkronisasi.',
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<KategoriCubit>().syncKategoris(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: kategoris.length,
        itemBuilder: (context, index) {
          final k = kategoris[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              onTap: () {
                context.read<LaporanCubit>().loadLaporans(kategoriId: k.id);
                setState(() => _tabIndex = 0);
              },
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                child: const Icon(
                  Icons.folder_copy_outlined,
                  color: AppColors.primary,
                ),
              ),
              title: Text(
                k.namaKategori,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                k.deskripsi ?? '${k.laporansCount} laporan terkait',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Chip(label: Text('${k.laporansCount}')),
                  if (token != null)
                    IconButton(
                      tooltip: 'Ubah kategori',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _showKategoriDialog(token, kategori: k),
                    ),
                  if (token != null)
                    IconButton(
                      tooltip: 'Hapus kategori',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                      onPressed: () async {
                        final ok = await confirmDialog(
                          context,
                          title: 'Hapus Kategori?',
                          message: 'Hapus "${k.namaKategori}"?',
                        );
                        if (!ok || !context.mounted) return;
                        final err = await context
                            .read<KategoriCubit>()
                            .deleteKategori(token: token, id: k.id);
                        if (!context.mounted) return;
                        if (err != null) {
                          showSnack(context, err, isError: true);
                        } else {
                          showSnack(context, 'Kategori dihapus');
                        }
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
