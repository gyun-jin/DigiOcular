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
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

    // 2. DB에 저장된 UTC 시간 형식으로 변환
    final startUtc = startOfDay.toUtc().toIso8601String();
    final endUtc = endOfDay.toUtc().toIso8601String();

    try {
      // 3. 내 폴더(uid) -> sessions 폴더에서 해당 날짜 사이의 기록 가져오기
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('SessionResult')
          .where('play_date', isGreaterThanOrEqualTo: startUtc)
          .where('play_date', isLessThanOrEqualTo: endUtc)
          .orderBy('play_date')
          .get();

      // 4. 받아온 데이터를 달력 리스트 형태(PlayRow)로 변환
      final List<PlayRow> fetchedPlays = snap.docs.map((doc) {
        final data = doc.data();

        // DB에 있는 게임 이름(game_type) 그대로 가져오기
        final String gameName = data['game_type'] ?? '알 수 없는 게임';
        final String playDateUtc = data['play_date'] ?? '';

        String timeStr = '';
        if (playDateUtc.isNotEmpty) {
          // UTC를 한국 시간으로 바꾸고 시간:분(HH:mm) 모양으로 만들기
          final localTime = DateTime.parse(playDateUtc).toLocal();
          final h = localTime.hour.toString().padLeft(2, '0');
          final m = localTime.minute.toString().padLeft(2, '0');
          timeStr = '$h:$m';
        }

        return PlayRow(title: gameName, timeRange: timeStr);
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
      onSelectDate: (d) => setState(() => _selectedDate = d),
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
