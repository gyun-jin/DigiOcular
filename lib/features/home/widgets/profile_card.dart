import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text.dart';
import 'app_card.dart';

class ProfileCard extends StatelessWidget {
  final String userName;
  final String gender;
  final String age;
  final String height;
  final String weight;

  const ProfileCard({
    super.key,
    required this.userName,
    required this.gender,
    required this.age,
    required this.height,
    required this.weight,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('나의 프로필', style: AppText.title24),
            const SizedBox(height: 16),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  flex: 5,
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 52,
                        backgroundColor: const Color(0xFFDDEFF1),
                        child: const Icon(Icons.person_rounded, size: 44, color: AppColors.primary),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '$userName 님',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: AppColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  width: 1,
                  height: 150,
                  color: AppColors.divider,
                ),

                Flexible(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      children: [
                        _InfoRow(label: '성별', value: gender),
                        const SizedBox(height: 14),
                        _InfoRow(label: '나이', value: age),
                        const SizedBox(height: 14),
                        _InfoRow(label: '키', value: height),
                        const SizedBox(height: 14),
                        _InfoRow(label: '몸무게', value: weight),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.textDark,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppColors.textSub,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
          ),
        ),
      ],
    );
  }
}
