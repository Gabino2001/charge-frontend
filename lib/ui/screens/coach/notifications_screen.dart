import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/health.dart';
import '../../../data/repositories/charge_api.dart';
import '../../../state/notifications_controller.dart';
import '../../widgets/common.dart';

/// Notifications du préparateur (exercices terminés, ressentis…).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = <AppNotification>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ChargeApi api = context.read<ChargeApi>();
    try {
      final List<AppNotification> n = await api.notifications();
      if (!mounted) return;
      setState(() {
        _items = n;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.friendly;
          _loading = false;
        });
      }
    }
  }

  Future<void> _markRead(AppNotification n) async {
    if (n.read) return;
    final ChargeApi api = context.read<ChargeApi>();
    final NotificationsController c = context.read<NotificationsController>();
    try {
      await api.markNotificationRead(n.id);
      if (!mounted) return;
      setState(() => _items = _items.map((AppNotification x) => x.id == n.id ? AppNotification(id: x.id, message: x.message, read: true, relatedExerciseId: x.relatedExerciseId, createdAt: x.createdAt) : x).toList());
      c.setUnread(_items.where((AppNotification x) => !x.read).length);
    } on ApiException {
      // Pas bloquant.
    }
  }

  Future<void> _markAll() async {
    for (final AppNotification n in _items.where((AppNotification x) => !x.read).toList()) {
      await _markRead(n);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasUnread = _items.any((AppNotification n) => !n.read);
    return Scaffold(
      appBar: AppBar(
        title: const Text('NOTIFICATIONS'),
        actions: <Widget>[if (hasUnread) TextButton(onPressed: _markAll, child: const Text('Tout lire'))],
      ),
      body: _loading
          ? const SkeletonList(itemHeight: 70)
          : _error != null
              ? ErrorState(message: _error!, onRetry: () {
                  setState(() => _loading = true);
                  _load();
                })
              : _items.isEmpty
                  ? const EmptyState(icon: Icons.notifications_none_rounded, title: 'Aucune notification', message: 'Tu seras prévenu quand un joueur termine un exercice.')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ResponsiveCenter(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                          itemCount: _items.length,
                          separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 8),
                          itemBuilder: (BuildContext c, int i) {
                            final AppNotification n = _items[i];
                            return AppCard(
                              accent: n.read ? null : AppColors.red,
                              onTap: () => _markRead(n),
                              child: Row(
                                children: <Widget>[
                                  Icon(n.read ? Icons.notifications_none_rounded : Icons.notifications_active_rounded, color: n.read ? AppColors.steel : AppColors.red),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(n.message, style: AppText.body(14, weight: n.read ? FontWeight.w400 : FontWeight.w600, height: 1.35)),
                                        const SizedBox(height: 4),
                                        Text(n.createdAt == null ? '' : _ago(n.createdAt!), style: AppText.body(12, color: AppColors.steel)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
    );
  }

  String _ago(DateTime d) {
    final Duration diff = DateTime.now().difference(d.toLocal());
    if (diff.inMinutes < 1) return 'à l’instant';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    return 'il y a ${diff.inDays} j';
  }
}
