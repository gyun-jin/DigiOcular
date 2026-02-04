import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

enum DrawerItem {
  home,
  stats,
  statsAll,
  statsTracking,
  statsJump,
  statsFixation,
  ranking,
  test,
  logout,
}

class AppDrawer extends StatelessWidget {
  final String userName;
  final DrawerItem selected;
  final void Function(DrawerItem item) onTap;

  // 여기 값으로 “햄버거 창 가로 폭”을 조절합니다.
  final double drawerWidth;

  const AppDrawer({
    super.key,
    required this.userName,
    required this.selected,
    required this.onTap,
    this.drawerWidth = 200,
  });

  bool get _isStatsSelected =>
      selected == DrawerItem.stats ||
          selected == DrawerItem.statsAll ||
          selected == DrawerItem.statsTracking ||
          selected == DrawerItem.statsJump ||
          selected == DrawerItem.statsFixation;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: drawerWidth,
            height: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
                  blurRadius: 24,
                  offset: const Offset(6, 0),
                ),
              ],
            ),
            child: Column(
              children: [
                _Header(userName: userName),
                const SizedBox(height: 18),

                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      _Item(
                        icon: Icons.home_rounded,
                        label: '홈',
                        active: selected == DrawerItem.home,
                        onTap: () => onTap(DrawerItem.home),
                      ),

                      // 통계: 부모는 펼치기만, 하위에서만 이동
                      _StatsExpansion(
                        expanded: _isStatsSelected,
                        activeParent: _isStatsSelected,
                        selected: selected,
                        onTap: onTap,
                      ),

                      _Item(
                        icon: Icons.emoji_events_rounded,
                        label: '랭킹',
                        active: selected == DrawerItem.ranking,
                        onTap: () => onTap(DrawerItem.ranking),
                      ),
                      _Item(
                        icon: Icons.camera_alt_rounded,
                        label: '검사',
                        active: selected == DrawerItem.test,
                        onTap: () => onTap(DrawerItem.test),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                  child: _Item(
                    icon: Icons.logout_rounded,
                    label: '로그아웃',
                    active: false,
                    onTap: () => onTap(DrawerItem.logout),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsExpansion extends StatefulWidget {
  final bool expanded;
  final bool activeParent;
  final DrawerItem selected;
  final void Function(DrawerItem item) onTap;

  const _StatsExpansion({
    required this.expanded,
    required this.activeParent,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_StatsExpansion> createState() => _StatsExpansionState();
}

class _StatsExpansionState extends State<_StatsExpansion> {
  late bool _expanded = widget.expanded;

  @override
  void didUpdateWidget(covariant _StatsExpansion oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 외부에서 선택 상태가 바뀌면 펼침도 따라가게
    if (oldWidget.expanded != widget.expanded) {
      _expanded = widget.expanded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final parentBg = widget.activeParent ? const Color(0xFFEAF0F4) : Colors.transparent;
    final parentIconColor = widget.activeParent ? AppColors.primary : const Color(0xFF7A8B90);
    final parentTextColor = widget.activeParent ? AppColors.primary : const Color(0xFF3C4A4F);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: parentBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: _expanded,
            onExpansionChanged: (v) => setState(() => _expanded = v),
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            childrenPadding: const EdgeInsets.only(left: 44, right: 12, bottom: 6),

            leading: Icon(Icons.insights_rounded, color: parentIconColor),
            title: Text(
              '통계',
              style: TextStyle(fontWeight: FontWeight.w900, color: parentTextColor),
            ),


            children: [
              _SubItem(
                label: '전체',
                active: widget.selected == DrawerItem.statsAll,
                onTap: () => widget.onTap(DrawerItem.statsAll),
              ),
              _SubItem(
                label: '추적',
                active: widget.selected == DrawerItem.statsTracking,
                onTap: () => widget.onTap(DrawerItem.statsTracking),
              ),
              _SubItem(
                label: '도약',
                active: widget.selected == DrawerItem.statsJump,
                onTap: () => widget.onTap(DrawerItem.statsJump),
              ),
              _SubItem(
                label: '주시',
                active: widget.selected == DrawerItem.statsFixation,
                onTap: ()=> widget.onTap(DrawerItem.statsFixation),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _SubItem extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SubItem({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = active ? const Color(0xFFEAF0F4) : Colors.transparent;
    final textColor = active ? AppColors.primary : const Color(0xFF3C4A4F);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: textColor,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  const _Header({required this.userName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFDDEFF1),
            child: const Icon(Icons.person_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              userName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: Color(0xFF1F2A2E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _Item({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = active ? const Color(0xFFEAF0F4) : Colors.transparent;
    final iconColor = active ? AppColors.primary : const Color(0xFF7A8B90);
    final textColor = active ? AppColors.primary : const Color(0xFF3C4A4F);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
