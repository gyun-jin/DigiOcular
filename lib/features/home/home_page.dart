import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/auth/auth_state.dart';
import '../../theme/app_spacing.dart';

import '../common/app_shell.dart';
import '../stats/stats_types.dart';

import 'widgets/app_drawer.dart';
import 'widgets/calendar_card.dart';
import 'widgets/profile_card.dart';
import 'widgets/ranking_card.dart';
import 'widgets/side_nav.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime _focusedMonth = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  bool _statsExpanded = false;
  StatsTab _statsTab = StatsTab.all;

  List<PlayRow> _todayPlays = [];

  @override
  void initState() {
    super.initState();
    // 화면이 처음 켜질 때 오늘 날짜 데이터를 불러옵니다.
    _fetchDailySessions(_selectedDate);
  }

  // 선택한 날짜의 게임 내역을 파이어베이스에서 불러오는 함수
  Future<void> _fetchDailySessions(DateTime date) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1. 한국 시간 기준 검색할 날짜의 시작과 끝
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59,999);

    try {
      // 2. play_date(시작 시간)를 기준으로 해당 날짜의 게임 세션을 전부 가져옴
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('SessionResult')
          .where('play_date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('play_date', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .orderBy('play_date')
          .get();

      // 4. 받아온 데이터를 달력 리스트 형태(PlayRow)로 변환
      final List<PlayRow> fetchedPlays = snap.docs.map((doc) {
        final data = doc.data();

        // 게임 이름(game_type) 가져오기
        final String gameName = data['game_type'] ?? '알 수 없는 게임';

        // DB에 있는 게임 이름(game_type) 그대로 가져오기
        final Timestamp? startTs = data['play_date'] as Timestamp?;
        final Timestamp? endTs = data['end_time'] as Timestamp?;

        String timeRangeStr = '';
        if (startTs != null && endTs != null) {
          // Timestamp를 플러터 DateTime으로 변환
          final startTime = startTs.toDate().toLocal();
          final endTime = endTs.toDate().toLocal();

          // HH:mm 포맷으로 만들기 (예: 09:00, 12:30)
          final startH = startTime.hour.toString().padLeft(2, '0');
          final startM = startTime.minute.toString().padLeft(2, '0');
          final endH = endTime.hour.toString().padLeft(2, '0');
          final endM = endTime.minute.toString().padLeft(2, '0');

          // 사진에 나온 것처럼 "시작시간 ~ 종료시간" 형태로 조립합니다.
          timeRangeStr = '$startH:$startM ~ $endH:$endM';
        }
        // 혹시라도 게임이 비정상 종료되어서 end_time이 없는 경우를 위한 예외 처리
        else if (startTs != null) {
          final startTime = startTs.toDate().toLocal();
          final startH = startTime.hour.toString().padLeft(2, '0');
          final startM = startTime.minute.toString().padLeft(2, '0');
          timeRangeStr = '$startH:$startM ~ 종료알수없음';
        }

        return PlayRow(title: gameName, timeRange: timeRangeStr);
      }).toList();

      // 5. 화면에 반영하기
      if (mounted) {
        setState(() {
          _todayPlays = fetchedPlays;
        });
      }
    } catch (e) {
      debugPrint("데이터 불러오기 에러: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final userName = auth.userName ?? 'User';

    return AppShell(
      userName: userName,
      drawerSelected: DrawerItem.home,
      onDrawerTap: (_) {},
      sideSelected: NavItem.home,
      onSideNavTap: (_) {},
      statsExpanded: _statsExpanded,
      statsTab: _statsTab,
      onStatsExpandedChanged: (v) => setState(() => _statsExpanded = v),
      onStatsTabTap: (t) => setState(() => _statsTab = t),
      mobileBody: _buildMobileBody(userName),
      wideBody: _buildWideBody(userName),
    );
  }

  Widget _buildWideBody(String userName) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useSingleColumn = constraints.maxWidth < 900;

        if (useSingleColumn) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.cardTopGap),
                  child: _calendarCard(),
                ),
                const SizedBox(height: 12),
                _rightColumn(userName),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(top: AppSpacing.pagePadding),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.cardTopGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _calendarCard(),
                  ),
                  const SizedBox(width: AppSpacing.gap),
                  Expanded(
                    flex: 4,
                    child: _rightColumn(userName),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobileBody(String userName) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _calendarCard(),
          const SizedBox(height: 12),
          _rightColumn(userName),
        ],
      ),
    );
  }

  Widget _calendarCard() {
    return CalendarCard(
      focusedMonth: _focusedMonth,
      selectedDate: _selectedDate,
      todayPlays: _todayPlays,
      onPrevMonth: () => setState(() {
        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
      }),
      onNextMonth: () => setState(() {
        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
      }),
      onSelectDate: (d) {
        setState(() => _selectedDate = d);
        _fetchDailySessions(d);
      },
    );
  }

  Widget _rightColumn(String userName) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCard(
          userName: userName,
          gender: '여',
          age: '62세',
          height: '172cm',
          weight: '64kg',
        ),
        const SizedBox(height: 12),
        const RankingCard(
          tier: 'Silver',
          subtitle: '다음 등급까지 250점 남았어요.',
          progress: 0.58,
        ),
      ],
    );
  }
}
