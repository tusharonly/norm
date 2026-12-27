import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

class AppRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();

  static void push(
    Widget page, {
    bool fullscreenDialog = false,
  }) {
    navigatorKey.currentState?.push(
      route(page, fullscreenDialog: fullscreenDialog),
    );
  }

  static void pop<T extends Object?>([T? result]) {
    navigatorKey.currentState?.pop(result);
  }

  static PageRoute<dynamic> route(
    Widget page, {
    bool fullscreenDialog = false,
  }) {
    if (Platform.isIOS) {
      return CupertinoPageRoute(
        builder: (context) => page,
        fullscreenDialog: fullscreenDialog,
      );
    }
    return MaterialPageRoute(
      builder: (context) => page,
      fullscreenDialog: fullscreenDialog,
    );
  }
}
