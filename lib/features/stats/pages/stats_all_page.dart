import 'package:flutter/material.dart';
import '../../../theme/app_spacing.dart';
import '../widgets/score_graph_card_sf.dart';

class StatsAllPage extends StatelessWidget {
  const StatsAllPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 1100 ? 2 : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: AppSpacing.gap,
            mainAxisSpacing: AppSpacing.gap,
            mainAxisExtent: cols == 1 ? 200 : 220,
          ),
          itemCount: 6,
          itemBuilder: (context, i) {
            return const ScoreGraphCardSf(
              title: '리듬 맞추기',
              myAvg: 75,
              peerAvg: 32,
              score: 75,
              maxScore: 22,
            );
          },
        );
      },
    );
  }
}
