import 'package:flutter/widgets.dart';

import '../data/portfolio_data.dart';
import 'chat_demo.dart';
import 'face_check_demo.dart';
import 'loan_fix_demo.dart';
import 'offline_sync_demo.dart';
import 'otp_demo.dart';
import 'planner_demo.dart';
import 'route_map_demo.dart';

/// Every live demo behind one entry point, so Work can load them as a
/// deferred library: their code arrives in its own file after the page's
/// first frame instead of making the first download bigger.
Widget buildDemo(DemoKind kind) => switch (kind) {
  DemoKind.loanFix => const LoanFixDemo(),
  DemoKind.faceCheck => const FaceCheckDemo(),
  DemoKind.offlineSync => const OfflineSyncDemo(),
  DemoKind.planner => const PlannerDemo(),
  DemoKind.chat => const ChatDemo(),
  DemoKind.routeMap => const RouteMapDemo(),
  DemoKind.otp => const OtpDemo(),
};
