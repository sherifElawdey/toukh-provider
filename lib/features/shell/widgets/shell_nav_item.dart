import 'package:flutter/material.dart';
import 'package:toukh_ui/toukh_ui.dart';

class ShellNavItem {
  const ShellNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.supportBadge = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// Shows unread Technical Support replies on this tab (Settings).
  final bool supportBadge;

  /// [icon] with the support unread badge when [supportBadge].
  Widget badged(Widget icon) =>
      supportBadge ? ToukhSupportUnreadBadge(child: icon) : icon;
}
