import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum SyncBannerStatus {
  synced,
  pending,
  capReached,
  syncing,
}

/// Compact official top status strip displaying offline/sync state and a manual
/// "مزامنة الآن" action button.
final class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({
    super.key,
    required this.status,
    this.pendingCount = 0,
    this.onSyncNow,
  });

  final SyncBannerStatus status;
  final int pendingCount;
  final VoidCallback? onSyncNow;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon, String label) = switch (status) {
      SyncBannerStatus.synced => (
          AppColors.successTint,
          AppColors.success,
          Icons.check_circle_outline,
          'البيانات متزامنة بالكامل',
        ),
      SyncBannerStatus.pending => (
          AppColors.warningTint,
          AppColors.warning,
          Icons.cloud_upload_outlined,
          'توجد $pendingCount عمليات بانتظار المزامنة',
        ),
      SyncBannerStatus.capReached => (
          AppColors.dangerTint,
          AppColors.danger,
          Icons.warning_amber_rounded,
          'تم بلوغ حد العمل بدون إنترنت — يرجى المزامنة الآن',
        ),
      SyncBannerStatus.syncing => (
          AppColors.surface,
          AppColors.primaryNavy,
          Icons.sync,
          'جارٍ المزامنة مع الخادم...',
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        border: const Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: fg, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySecondary.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (status == SyncBannerStatus.syncing)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryNavy,
              ),
            )
          else if (onSyncNow != null)
            TextButton(
              onPressed: onSyncNow,
              style: TextButton.styleFrom(
                foregroundColor: fg,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: const Size(0, 32),
                side: BorderSide(color: fg.withValues(alpha: 0.45), width: 1),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(6)),
                ),
              ),
              child: const Text(
                'مزامنة الآن',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
