import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../utils/helpers.dart';

/// Bar status koneksi, waktu sinkronisasi terakhir, tombol sync,
/// dan tombol ganti tema (Light / Dark Mode).
class SyncStatusBar extends StatelessWidget {
  final DateTime? lastSync;
  final bool isSyncing;
  final VoidCallback onSyncTap;

  const SyncStatusBar({
    super.key,
    required this.lastSync,
    required this.isSyncing,
    required this.onSyncTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityCubit>().state;
    final isDark = context.watch<ThemeCubit>().isDark;
    final statusColor = isOnline ? AppColors.success : AppColors.danger;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  size: 14,
                  color: statusColor,
                ),
                const SizedBox(width: 5),
                Text(
                  isOnline ? 'Online' : 'Offline • Lokal',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              lastSync == null
                  ? 'Belum sinkron'
                  : 'Sync: ${formatTanggal(lastSync)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGrey,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sinkronkan sekarang',
            visualDensity: VisualDensity.compact,
            onPressed: isSyncing ? null : onSyncTap,
            icon: isSyncing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, color: AppColors.primary),
          ),
          IconButton(
            tooltip: isDark ? 'Ganti ke Light Mode' : 'Ganti ke Dark Mode',
            visualDensity: VisualDensity.compact,
            onPressed: () => context.read<ThemeCubit>().toggleTheme(),
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
