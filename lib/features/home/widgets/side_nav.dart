import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../stats/stats_types.dart';

enum NavItem { home, stats, ranking, logout }

class SideNav extends StatelessWidget {
  final bool compact;
  final NavItem selected;
  final String userName;
  final void Function(NavItem item) onTap;

  // 높이가 명확한 부모에서만 true로 사용
  final bool fillHeight;

  // 통계 하위 메뉴 상태/콜백
  final bool statsExpanded;
  final StatsTab statsTab;
  final void Function(bool expanded) onStatsExpandedChanged;
  final void Function(StatsTab tab) onStatsTabTap;

  const SideNav({
    super.key,
    required this.compact,
    required this.selected,
    required this.userName,
    required this.onTap,
    this.fillHeight = false,
    required this.statsExpanded,
    required this.statsTab,
    required this.onStatsExpandedChanged,
    required this.onStatsTabTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final canUseSpacer = fillHeight && c.hasBoundedHeight;

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: canUseSpacer ? MainAxisSize.max : MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  userName,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 6),

              _NavTile(
                compact: compact,
                icon: Icons.home_rounded,
                text: '홈',
                active: selected == NavItem.home,
                onTap: () => onTap(NavItem.home),
              ),

              _NavTile(
                compact: compact,
                icon: Icons.insights_rounded,
                text: '통계',
                active: selected == NavItem.stats,
                trailing: compact
                    ? null
                    : Icon(
                        statsExpanded ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                        color: const Color(0xFF7A8B90),
                      ),
                onTap: () {
                  // 통계 부모는 이동하지 않고 하위 메뉴만 펼침/접힘
                  onStatsExpandedChanged(!statsExpanded);
                },
              ),

              if (!compact && statsExpanded) ...[
                const SizedBox(height: 4),
                _SubNavTile(
                  text: '전체',
                  active: statsTab == StatsTab.all,
                  onTap: () => onStatsTabTap(StatsTab.all),
                ),
                _SubNavTile(
                  text: '추적',
                  active: statsTab == StatsTab.tracking,
                  onTap: () => onStatsTabTap(StatsTab.tracking),
                ),
                _SubNavTile(
                  text: '도약',
                  active: statsTab == StatsTab.jump,
                  onTap: () => onStatsTabTap(StatsTab.jump),
                ),
                _SubNavTile(
                  text: '고정',
                  active: statsTab == StatsTab.fixation,
                  onTap: () => onStatsTabTap(StatsTab.fixation),
                ),
                const SizedBox(height: 6),
              ],

              _NavTile(
                compact: compact,
                icon: Icons.emoji_events_rounded,
                text: '랭킹',
                active: selected == NavItem.ranking,
                onTap: () => onTap(NavItem.ranking),
              ),

              if (canUseSpacer) const Spacer(),

              const Divider(height: 1),
              _NavTile(
                compact: compact,
                icon: Icons.logout_rounded,
                text: '로그아웃',
                active: false,
                onTap: () => onTap(NavItem.logout),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavTile extends StatelessWidget {
  final bool compact;
  final IconData icon;
  final String text;
  final bool active;
  final VoidCallback onTap;
  final Widget? trailing;

  const _NavTile({
    required this.compact,
    required this.icon,
    required this.text,
    required this.active,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 12),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFEAF3F4) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment:
                compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: active ? AppColors.primary : const Color(0xFF7A8B90),
              ),
              if (!compact) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color:
                          active ? AppColors.primary : const Color(0xFF3C4A4F),
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SubNavTile extends StatelessWidget {
  final String text;
  final bool active;
  final VoidCallback onTap;

  const _SubNavTile({
    required this.text,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 44, right: 12, top: 2, bottom: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFEAF3F4) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: active ? AppColors.primary : const Color(0xFF3C4A4F),
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
