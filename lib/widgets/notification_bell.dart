import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigation/my_navigator_route.dart';
import 'circle_icon_button.dart';

/// Bell button with an unread badge that opens the Notifications screen.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, required this.unread});

  final int unread;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: unread > 0,
      label: Text('$unread'),
      child: CircleIconButton(
        icon: 'assets/icons/bell.svg',
        onTap: () => context.push(MyNavigatorRoute.notifications.path),
      ),
    );
  }
}
