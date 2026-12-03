import 'package:flutter/material.dart';

import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class RestTimerBanner extends StatelessWidget {
  final GymStore store;
  const RestTimerBanner({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    if (!store.isRestRunning) return const SizedBox.shrink();

    final isAlmostDone = store.restRemainingSeconds <= 5;
    final accent = isAlmostDone ? AppColors.amber : AppColors.secondary;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.65), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: LinearProgressIndicator(
              value: store.restProgress,
              minHeight: 4,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(Icons.timer_rounded, color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DESCANSO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      Formatters.timerMMSS(store.restRemainingSeconds),
                      style: monoStyle.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _QuickAdjustBtn(
                  label: '-15s',
                  onTap: () => store.adjustRestTimer(-15),
                ),
                const SizedBox(width: 6),
                _QuickAdjustBtn(
                  label: '+15s',
                  onTap: () => store.adjustRestTimer(15),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: store.stopRestTimer,
                  tooltip: 'Omitir descanso',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.coralSoft,
                    foregroundColor: AppColors.coral,
                  ),
                  icon: const Icon(Icons.skip_next_rounded, size: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAdjustBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAdjustBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: monoStyle.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
