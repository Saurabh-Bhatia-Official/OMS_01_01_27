import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/widgets/oms_logo.dart';

class SidebarItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const SidebarItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

/// Reusable dark-blue gradient navigation sidebar for Desktop and Drawer for Mobile.
class OmsSidebar extends StatefulWidget {
  final List<SidebarItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;
  final String portalLabel;
  final String? officeBadge;
  final bool isLightTheme;

  const OmsSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
    required this.portalLabel,
    this.officeBadge,
    this.isLightTheme = false,
  });

  @override
  State<OmsSidebar> createState() => _OmsSidebarState();
}

class _OmsSidebarState extends State<OmsSidebar> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final isLightTheme = widget.isLightTheme;
    final items = widget.items;
    final selectedIndex = widget.selectedIndex;
    final onSelect = widget.onSelect;
    final onLogout = widget.onLogout;
    final portalLabel = widget.portalLabel;
    final officeBadge = widget.officeBadge;

    final filteredIndices = <int>[];
    final q = _query.trim().toLowerCase();
    for (var i = 0; i < items.length; i++) {
      if (q.isEmpty || items[i].label.toLowerCase().contains(q)) {
        filteredIndices.add(i);
      }
    }

    final background = isLightTheme ? AppColors.white : null;
    final gradient = isLightTheme ? null : AppColors.sidebarGradient;
    final primaryText = isLightTheme ? AppColors.textPrimary : AppColors.white;
    return Container(
      width: 256,
      decoration: const BoxDecoration().copyWith(
        color: background,
        gradient: gradient,
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
              child: OmsLogo(size: 40, lightText: !isLightTheme),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isLightTheme
                      ? AppColors.background
                      : AppColors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isLightTheme
                        ? AppColors.border
                        : AppColors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      portalLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: isLightTheme
                            ? AppColors.textSecondary
                            : AppColors.lightBlue.withValues(alpha: 0.85),
                      ),
                    ),
                    if (officeBadge != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        officeBadge,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (items.length > 10)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isLightTheme ? AppColors.textPrimary : AppColors.white,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Filter modules...',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: isLightTheme
                            ? AppColors.textSecondary
                            : AppColors.lightBlue.withValues(alpha: 0.6),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: isLightTheme
                            ? AppColors.textSecondary
                            : AppColors.lightBlue.withValues(alpha: 0.7),
                      ),
                      isDense: true,
                      filled: true,
                      fillColor: isLightTheme
                          ? AppColors.background
                          : AppColors.white.withValues(alpha: 0.08),
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: filteredIndices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (context, pos) {
                  final index = filteredIndices[pos];
                  final item = items[index];
                  final selected = index == selectedIndex;
                  return Material(
                    color:
                        selected ? AppColors.primaryBlue : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelect(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected ? item.selectedIcon : item.icon,
                              size: 20,
                              color: selected
                                  ? AppColors.white
                                  : (isLightTheme
                                      ? AppColors.textSecondary
                                      : AppColors.lightBlue
                                          .withValues(alpha: 0.78)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppColors.white
                                      : (isLightTheme
                                          ? primaryText
                                          : AppColors.lightBlue
                                              .withValues(alpha: 0.85)),
                                ),
                              ),
                            ),
                            if (selected)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Divider(
                color: isLightTheme
                    ? AppColors.divider
                    : AppColors.white.withValues(alpha: 0.14),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: Material(
                color: isLightTheme
                    ? AppColors.lightRed
                    : AppColors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onLogout,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.logout_rounded,
                          size: 20,
                          color: Color(0xFFFFB4B4),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFFD5D5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
