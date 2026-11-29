import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/pocko_snack.dart';
import 'trip_controller.dart';

/// Pull-to-refresh for every tab: catches up with the group's latest expenses
/// and repayments from the server, then says what happened.
Future<void> refreshTripFromGroup(BuildContext context, WidgetRef ref) async {
  final result = await ref
      .read(tripControllerProvider.notifier)
      .refreshFromCloud();
  if (!context.mounted) return;
  switch (result.outcome) {
    case TripRefreshOutcome.updated:
      final n = result.newExpenses;
      showPockoSnack(
        context,
        n == 1
            ? '1 new expense from the group'
            : '$n new expenses from the group',
        icon: Icons.cloud_done_rounded,
      );
    case TripRefreshOutcome.upToDate:
      showPockoSnack(
        context,
        'Up to date with the group',
        icon: Icons.cloud_done_rounded,
      );
    case TripRefreshOutcome.offline:
      showPockoSnack(
        context,
        'Offline: showing the copy saved on this device',
        detail: 'New expenses sync as soon as you are back online.',
        icon: Icons.cloud_off_rounded,
        success: false,
      );
    case TripRefreshOutcome.noGroup:
      break;
  }
}
