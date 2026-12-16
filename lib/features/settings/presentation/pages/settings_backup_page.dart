import 'dart:typed_data';
import 'package:drift/drift.dart' show Variable;
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/backup_service.dart';
import '../../../auth/providers/auth_providers.dart';
import '../widgets/settings_section.dart';

/// Eksport i jawne, destrukcyjne przywracanie kopii danych.
class SettingsBackupPage extends ConsumerStatefulWidget {
  const SettingsBackupPage({super.key});

  @override
  ConsumerState<SettingsBackupPage> createState() => _SettingsBackupPageState();
}

class _SettingsBackupPageState extends ConsumerState<SettingsBackupPage> {
  bool _isProcessing = false;
  int _operation = 0;
  late final CachedAuthWriteAuthority _authority;

  @override
  void initState() {
    super.initState();
    _authority = ref.read(cachedAuthWriteAuthorityProvider);
    _authority.revision.addListener(_invalidateOperation);
  }

  void _invalidateOperation() {
    _operation++;
    if (mounted && _isProcessing) setState(() => _isProcessing = false);
  }

  @override
  void dispose() {
    _operation++;
    _authority.revision.removeListener(_invalidateOperation);
    super.dispose();
  }

  _BackupOperation _beginOperation() {
    final operation = ++_operation;
    final route = ModalRoute.of(context);
    return _BackupOperation(
      ref.read(appDatabaseProvider),
      _authority,
      // A popped route can remain mounted during its reverse animation.
      () => mounted && (route?.isCurrent ?? true) && operation == _operation,
    );
  }

  Future<void> _handleExport() async {
    final operation = _beginOperation();
    final backupService = ref.read(backupServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isProcessing = true);

    try {
      if (!await operation.captureBinding()) return;
      final bytes = await backupService.exportToBytes();
      // No private bytes cross the plugin boundary after back, logout or ABA.
      if (!await operation.isAuthorized()) return;
      final fileName = backupService.suggestedFileName();

      final xFile = XFile.fromData(
        bytes,
        name: fileName,
        mimeType: 'application/json',
      );

      await Share.shareXFiles(
        [xFile],
        text: 'FitBirek - backup danych treningowych',
        subject: fileName,
      );

      if (!await operation.isAuthorized()) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Eksport gotowy - wybierz gdzie zapisać.'),
        ),
      );
    } catch (_) {
      if (!await operation.isAuthorized()) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Eksport nie powiódł się. Spróbuj ponownie.'),
          backgroundColor: FitBirekColors.danger,
        ),
      );
    } finally {
      if (operation.isCurrent) setState(() => _isProcessing = false);
    }
  }

  Future<bool?> _confirmImport(String summary) => showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      title: const Text('Uwaga: import zastąpi dane'),
      content: Text(
        '$summary\n\n'
        'Przed zapisem powstanie lokalna kopia bezpieczeństwa. Zastąpi poprzednią kopię na tym urządzeniu.\n\n'
        'Import CAŁKOWICIE ZASTĄPI '
        'wszystkie obecne dane w aplikacji (profil, historia treningów, '
        'pomiary, rekordy, plany). Zmiany zostaną zsynchronizowane z kontem.\n\n'
        'Apple Zdrowie pozostaje bez zmian: próbki z kopii nie są '
        'odtwarzane, importów ani oczekujących usunięć nie kasujemy. '
        'Na nowym urządzeniu importy pobierze synchronizacja bieżącego konta.\n\n'
        'Kontynuować?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(backgroundColor: FitBirekColors.danger),
          child: const Text('Zastąp dane'),
        ),
      ],
    ),
  );

  Future<void> _handleImport({bool local = false}) async {
    final operation = _beginOperation();
    final backupService = ref.read(backupServiceProvider);
    final messenger = ScaffoldMessenger.of(context);

    try {
      if (!await operation.captureBinding()) return;
      setState(() => _isProcessing = true);

      final Uint8List? bytes;
      if (local) {
        bytes = (await backupService.restorePoint(operation.account!))?.archive;
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
          withData: true,
        );
        if (result == null || result.files.isEmpty) return;
        bytes = result.files.first.bytes;
      }
      if (!await operation.isAuthorized()) return;
      if (bytes == null) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Nie udało się odczytać pliku.'),
            backgroundColor: FitBirekColors.danger,
          ),
        );
        return;
      }

      final selected = bytes;
      final preview = BackupService.preview(selected);
      if (!preview.success) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(preview.message),
            backgroundColor: FitBirekColors.danger,
          ),
        );
        return;
      }
      final current = await backupService.currentSummary();
      if (!await operation.isAuthorized()) return;
      setState(() => _isProcessing = false);
      if (await _confirmImport('$current\n${preview.message}') != true) return;
      if (!await operation.isAuthorized()) return;
      setState(() => _isProcessing = true);

      // Keep the service's atomic restore intact; an outer transaction rolls
      // it back if this page/account is invalidated while restore is awaiting.
      final importResult = await operation.db.transaction(() async {
        if (!await operation.isAuthorized()) throw const _BackupCancelled();
        final result = local
            ? await backupService.restoreLocal(operation.account!, selected)
            : await backupService.importFromBytes(selected);
        if (!await operation.isAuthorized()) throw const _BackupCancelled();
        return result;
      });

      if (!await operation.isAuthorized()) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(importResult.message),
          backgroundColor: importResult.success
              ? FitBirekColors.success
              : FitBirekColors.danger,
          duration: const Duration(seconds: 5),
        ),
      );
    } on _BackupCancelled {
      // Deliberate rollback: never display a previous account's result.
    } catch (_) {
      if (!await operation.isAuthorized()) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Import nie powiódł się. Sprawdź plik i spróbuj ponownie.',
          ),
          backgroundColor: FitBirekColors.danger,
        ),
      );
    } finally {
      if (operation.isCurrent) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kopia zapasowa i przywracanie')),
      body: SafeArea(
        child: Stack(
          children: [
            SettingsPageLayout(
              child: Column(
                children: [
                  SettingsSection(
                    title: 'Zapisz kopię',
                    children: [
                      ListTile(
                        leading: const Icon(Icons.upload_file_outlined),
                        title: const Text('Eksport danych (JSON)'),
                        subtitle: const Text(
                          'Zapisz dane i historię bez lokalnych szkiców treningów',
                        ),
                        enabled: !_isProcessing,
                        onTap: _isProcessing ? null : _handleExport,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SettingsSection(
                    title: 'Przywróć dane',
                    children: [
                      ListTile(
                        leading: const Icon(Icons.download_outlined),
                        title: const Text('Import danych (JSON)'),
                        subtitle: const Text(
                          'Przywróć dane z kopii zapasowej (zastąpi obecne dane)',
                        ),
                        enabled: !_isProcessing,
                        onTap: _isProcessing ? null : _handleImport,
                      ),
                      _RestorePointTile(
                        onTap: _isProcessing
                            ? null
                            : () => _handleImport(local: true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_isProcessing)
              Container(
                color: Colors.black.withValues(alpha: 0.4),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

final _restoreDateProvider = Provider.autoDispose<Stream<DateTime?>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final authority = ref.watch(cachedAuthWriteAuthorityProvider);
  void changed() => ref.invalidateSelf();
  authority.revision.addListener(changed);
  ref.onDispose(() => authority.revision.removeListener(changed));
  final account = authority.state?.accountId;
  if (account == null) return Stream.value(null);
  return db
      .customSelect(
        'SELECT r.saved_at FROM restore_snapshots r JOIN sync_state s '
        'ON r.account_id = s.account_id WHERE s.offline_access = 1 AND s.id = 1 '
        'AND s.account_id = ?',
        variables: [Variable(account)],
        readsFrom: {db.restoreSnapshots, db.syncState},
      )
      .watchSingleOrNull()
      .map((row) => row?.read<DateTime>('saved_at'));
});

class _RestorePointTile extends ConsumerWidget {
  const _RestorePointTile({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(_restoreDateProvider);
    return StreamBuilder<DateTime?>(
      key: ObjectKey(stream),
      stream: stream,
      builder: (context, snapshot) => _tile(snapshot.data),
    );
  }

  Widget _tile(DateTime? date) {
    if (date == null) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.restore),
      title: const Text('Przywróć stan sprzed importu'),
      subtitle: Text(
        'Kopia lokalna • ${DateFormat('dd.MM.yyyy HH:mm').format(date.toLocal())}',
      ),
      enabled: onTap != null,
      onTap: onTap,
    );
  }
}

/// Captured synchronously, without bootstrapping auth or HTTP. The durable
/// deviceId is a revocation generation and also protects against other tabs.
class _BackupOperation {
  _BackupOperation(this.db, this.authority, this.isAlive)
    : epoch = authority.epoch,
      account = authority.state?.accountId;

  final AppDatabase db;
  final CachedAuthWriteAuthority authority;
  final bool Function() isAlive;
  final int epoch;
  final String? account;
  String? _bindingId;

  bool get isCurrent =>
      isAlive() &&
      authority.epoch == epoch &&
      authority.state?.isSignedIn == true &&
      account != null &&
      authority.state?.accountId == account;

  Future<bool> captureBinding() async {
    if (!isCurrent) return false;
    try {
      final binding = await db.syncDao.readState();
      if (!isCurrent ||
          binding?.accountId != account ||
          binding?.offlineAccess != true) {
        return false;
      }
      _bindingId = binding!.deviceId;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isAuthorized() async {
    if (!isCurrent || _bindingId == null) return false;
    try {
      final binding = await db.syncDao.readState();
      return isCurrent &&
          binding?.accountId == account &&
          binding?.offlineAccess == true &&
          binding?.deviceId == _bindingId;
    } catch (_) {
      return false;
    }
  }
}

class _BackupCancelled implements Exception {
  const _BackupCancelled();
}
