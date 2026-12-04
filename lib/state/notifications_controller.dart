import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/charge_api.dart';

/// Compteur de notifications non lues du préparateur (rafraîchi périodiquement).
class NotificationsController extends ChangeNotifier {
  NotificationsController(this._api);

  final ChargeApi _api;
  int unread = 0;
  Timer? _timer;

  void start() {
    _timer?.cancel();
    refresh();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => refresh());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    unread = 0;
  }

  Future<void> refresh() async {
    try {
      final int n = await _api.unreadCount();
      if (n != unread) {
        unread = n;
        notifyListeners();
      }
    } catch (_) {
      // Silencieux : le compteur n'est pas critique.
    }
  }

  void setUnread(int n) {
    unread = n < 0 ? 0 : n;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
