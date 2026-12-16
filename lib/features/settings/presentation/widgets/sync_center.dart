import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/sync/sync_service.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/sync/sync_status_tile.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../offline/providers/offline_sync_provider.dart';

final _summaryStream = Provider.autoDispose<Stream<OfflineSyncSummary>>((ref) {
  final authority = ref.watch(cachedAuthWriteAuthorityProvider);
  return watchOfflineSync(
    ref.watch(appDatabaseProvider),
    () => authority.state,
    authorityChanges: authority.revision,
  );
});

class SyncCenter extends ConsumerWidget {
  const SyncCenter({super.key});

  Future<void> _recover(BuildContext context, WidgetRef ref) async {
    final sync = ref.read(syncServiceProvider);
    final authority = ref.read(cachedAuthWriteAuthorityProvider);
    final account = authority.state?.accountId;
    final epoch = authority.epoch;
    if (account == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Ponowić scalanie profilu?'),
        content: const Text(
          'Najpierw zapisz kopię danych i pobierz poprawione dane przez „Synchronizuj teraz”. '
          'Aplikacja sprawdzi zgodność profilu i spróbuje wysłać scalone zmiany. '
          'Jeśli danych nie da się bezpiecznie połączyć, blokada pozostanie.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Mam kopię, ponów'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted || authority.epoch != epoch) {
      return;
    }
    try {
      await sync.retryCurrentProfile(account);
    } catch (_) {
      if (!context.mounted || authority.epoch != epoch) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nie udało się scalić profilu. Zachowaj kopię i skontaktuj się z administratorem.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncServiceProvider);
    return StreamBuilder<OfflineSyncSummary>(
      stream: ref.watch(_summaryStream),
      builder: (context, snapshot) => _panel(context, ref, sync, snapshot.data),
    );
  }

  Widget _panel(
    BuildContext context,
    WidgetRef ref,
    SyncService sync,
    OfflineSyncSummary? summary,
  ) {
    final available = summary?.available == true;
    final formatter = DateFormat('dd.MM HH:mm:ss');
    final success = sync.lastSuccessAt;
    final retry = sync.nextRetryAt;
    final details = [
      'Ostatnia udana synchronizacja w tej sesji: ${success == null ? 'brak' : formatter.format(success)}',
      if (retry != null) 'Kolejna próba: ${formatter.format(retry)}',
      if (available) 'Wstrzymane rekordy z rozpoznanym ID: ${sync.heldCount}',
      if (sync.status == SyncStatus.error)
        'Nie udało się wymienić danych z serwerem. Ponów próbę ręcznie lub poczekaj.',
      if (sync.status == SyncStatus.conflict)
        'Zapisz kopię, zanim podejmiesz próbę odzyskania danych.',
    ].join('\n');
    return Column(
      children: [
        if (available)
          SyncStatusTile(
            status: sync.status,
            pending: summary!.pending,
            onRetry: sync.synchronize,
            onLogout: ref.read(authStateProvider.notifier).logout,
            showLogout: false,
          )
        else
          const ListTile(title: Text('Stan kolejki niedostępny')),
        ExpansionTile(
          title: const Text('Centrum synchronizacji'),
          children: [
            if (available)
              Padding(padding: const EdgeInsets.all(16), child: Text(details)),
            ListTile(
              title: const Text('Otwórz kopie i odzyskiwanie'),
              onTap: () => context.push('/settings/backup'),
            ),
            if (available && sync.canRetryProfile)
              ListTile(
                title: const Text('Ponów scalanie profilu'),
                onTap: () => _recover(context, ref),
              ),
            if (available)
              ListTile(
                title: const Text('Kopiuj diagnostykę'),
                subtitle: const Text(
                  'Tylko stan, liczby i czas. Bez danych treningowych.',
                ),
                onTap: () async {
                  try {
                    await Clipboard.setData(
                      ClipboardData(
                        text:
                            'FitBirek: ${sync.status.name}, oczekujące: ${summary!.pending}\n$details',
                      ),
                    );
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Schowek niedostępny.')),
                      );
                    }
                  }
                },
              ),
          ],
        ),
      ],
    );
  }
}
