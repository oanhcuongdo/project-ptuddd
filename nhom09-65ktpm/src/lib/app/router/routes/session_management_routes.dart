import 'package:flutter/material.dart';

import '../../../features/session_management/presentation/session_timer_screen.dart';
import '../route_helper.dart';

class SessionManagementRoutes {
  SessionManagementRoutes._();

  static const String timer = '/session/timer';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    if (settings.name != timer) return null;

    return RouteHelper.buildPage(settings, const SessionTimerScreen());
  }
}
