import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import 'app_card.dart';

class RankingCard extends StatelessWidget {
  final String tier;
  final String subtitle;
  final double progress;

  const RankingCard({
    super.key,
    required this.tier,
    required this.subtitle,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '나의 랭킹',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.textDark,
                fontSize: 23
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tier,
              style: const TextStyle(
                fontSize: 60,
                fontWeight: FontWeight.w900,
                color: Color(0xFF7D8B8F),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSub,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: progress.clamp(0.0, 1.0),
                backgroundColor: const Color(0xFFE6EFF1),
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
