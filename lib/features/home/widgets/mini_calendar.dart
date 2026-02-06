import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class MiniCalendar extends StatelessWidget {
  final DateTime month;
  final DateTime selected;
  final void Function(DateTime d) onSelect;

  final double weekdayFontSize;
  final double dayFontSize;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double weekdayToGridGap;

  const MiniCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.onSelect,
    this.weekdayFontSize = 20,
    this.dayFontSize = 20,
    this.mainAxisSpacing = 18,
    this.crossAxisSpacing = 8,
    this.weekdayToGridGap = 18,
  });

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);

    final int startWeekday = (first.weekday % 7);
    final int days = last.day;

    final List<DateTime?> cells = [];
    for (int i = 0; i < startWeekday; i++) {
      cells.add(null);
    }
    for (int d = 1; d <= days; d++) {
      cells.add(DateTime(month.year, month.month, d));
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    const week = ['일', '월', '화', '수', '목', '금', '토'];

    final int rows = (cells.length / 7).ceil();

    return LayoutBuilder(

      builder: (context, c) {
        final maxW = c.maxWidth;
        final cellSize = (maxW - crossAxisSpacing * 6) / 7;
        final gridHeight = (cellSize * rows) + (mainAxisSpacing * (rows - 1));
        final autoWeekFont = weekdayFontSize.clamp(12.0, cellSize * 0.42);
        final autoDayFont  = dayFontSize.clamp(12.0, cellSize * 0.48);


        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: List.generate(7, (i) {
                final w = week[i];
                final color = (i == 0)
                    ? Colors.red
                    : (i == 6)
                    ? Colors.blue
                    : AppColors.textSub;

                return Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: autoWeekFont,
                      ),
                    ),
                  ),
                );
              }),
            ),
            SizedBox(height: weekdayToGridGap),

            SizedBox(
              height: gridHeight,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: mainAxisSpacing,
                  crossAxisSpacing: crossAxisSpacing,
                  childAspectRatio: 1,
                ),
                itemCount: cells.length,
                itemBuilder: (_, i) {
                  final d = cells[i];
                  if (d == null) return const SizedBox.shrink();

                  final bool isSelected = _sameDate(d, selected);
                  final int dow = d.weekday % 7;

                  Color dayTextColor;
                  if (dow == 0) {
                    dayTextColor = Colors.red;
                  } else if (dow == 6) {
                    dayTextColor = Colors.blue;
                  } else {
                    dayTextColor = AppColors.dayText;
                  }

                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onSelect(d),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${d.day}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isSelected ? Colors.white : dayTextColor,
                          fontSize: autoDayFont,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
