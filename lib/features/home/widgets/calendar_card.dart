import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text.dart';
import 'app_card.dart';
import 'mini_calendar.dart';

class PlayRow {
  final String title;
  final String timeRange;
  const PlayRow({required this.title, required this.timeRange});
}

class CalendarCard extends StatelessWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final List<PlayRow> todayPlays;

  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final void Function(DateTime d) onSelectDate;

  const CalendarCard({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.todayPlays,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onSelectDate,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  const Spacer(),
                  IconButton(
                    tooltip: '이전 달',
                    onPressed: onPrevMonth,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _formatYm(focusedMonth),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSub,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '다음 달',
                    onPressed: onNextMonth,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 4, 5, 0),
              child: MiniCalendar(
                month: focusedMonth,
                selected: selectedDate,
                onSelect: onSelectDate,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
              child: Text(
                _formatMdWeekday(selectedDate),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: AppColors.textDark,
                ),
              ),
            ),
            const Divider(height: 1),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Text('플레이 내역', style: AppText.title20),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: todayPlays.isEmpty
                  ? const Align(
                      alignment: Alignment.topLeft,
                      child: Text('내역이 없습니다.', style: AppText.body18),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      primary: false,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: todayPlays.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final it = todayPlays[i];
                        return Row(
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Text('•', style: TextStyle(fontSize: 10, height: 1.0)),
                            ),
                            Expanded(
                              child: Text(
                                it.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dayText,
                                ),
                              ),
                            ),
                            Text(
                              it.timeRange,
                              style: const TextStyle(
                                color: AppColors.textSub,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatYm(DateTime d) => '${d.year}년 ${d.month}월';

String _formatMdWeekday(DateTime d) {
  const wk = ['일', '월', '화', '수', '목', '금', '토'];
  final dow = wk[d.weekday % 7];
  return '${d.month}월 ${d.day}일 ${dow}요일';
}
