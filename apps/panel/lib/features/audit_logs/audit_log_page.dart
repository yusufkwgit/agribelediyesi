import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../content/date_time_field.dart';
import '../users/staff_user.dart';
import '../users/user_repository.dart';
import 'audit_log_repository.dart';

/// Personelin panelde yaptığı işlemler. Kayıtlar buradan değiştirilemez.
class AuditLogListPage extends StatefulWidget {
  const AuditLogListPage({super.key});

  @override
  State<AuditLogListPage> createState() => _AuditLogListPageState();
}

class _AuditLogListPageState extends State<AuditLogListPage> {
  /// Kayıtların tutulmaya başlandığı yıl.
  static final DateTime _firstDate = DateTime(2026);

  late final AuditLogRepository _repository =
      context.read<AuditLogRepository>();

  List<StaffUser> _users = const [];
  List<AuditLog>? _items;
  bool _hasMore = false;
  String? _error;

  String? _userId;
  AuditModule? _module;
  DateTime? _from;
  DateTime? _to;

  /// Geç gelen eski yanıtın yeni filtrenin sonucunu ezmesini önler.
  int _lastRequest = 0;

  bool get _isFiltered =>
      _userId != null || _module != null || _from != null || _to != null;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _load();
  }

  /// Personel listesi yalnızca filtre içindir; gelmezse kayıtlar yine görünür.
  Future<void> _loadUsers() async {
    try {
      final List<StaffUser> users =
          await context.read<UserRepository>().fetchAll();
      if (mounted) setState(() => _users = users);
    } on ApiException {
      // Yenile düğmesi yeniden dener.
    }
  }

  Future<void> _load({bool isNextPage = false}) async {
    final int request = ++_lastRequest;
    final List<AuditLog> previous = isNextPage ? _items ?? const [] : const [];
    try {
      final AuditLogPage page = await _repository.fetchPage(
        userId: _userId,
        module: _module,
        from: _from,
        to: _to,
        before: previous.lastOrNull,
      );
      if (!mounted || request != _lastRequest) return;
      setState(() {
        _items = [...previous, ...page.items];
        _hasMore = page.hasMore;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted || request != _lastRequest) return;
      if (isNextPage) {
        showMessage(context, error.message);
      } else {
        setState(() => _error = error.message);
      }
    }
  }

  Future<void> _refresh() async {
    if (_users.isEmpty) _loadUsers();
    await _load();
  }

  void _filter(VoidCallback change) {
    setState(() {
      change();
      _items = null;
      _error = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final List<AuditLog>? items = _items;

    return PanelScaffold(
      title: 'İşlem Kayıtları',
      section: PanelRoutes.auditLogs,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: PanelList(
          children: [
            _filters(),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Yenile'),
              ),
            ),
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _refresh)
            else if (items == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              StatusMessage(
                text: _isFiltered
                    ? 'Seçtiğiniz filtrelere uygun kayıt yok.'
                    : 'Henüz işlem kaydı yok.',
              )
            else ...[
              for (final AuditLog item in items) _AuditLogRow(item),
              if (_hasMore)
                Center(
                  child: OutlinedButton(
                    onPressed: () => _load(isNextPage: true),
                    child: const Text('Daha fazla göster'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    final List<Widget> fields = [
      DropdownButtonFormField<String?>(
        key: const ValueKey('user'),
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Personel'),
        items: [
          const DropdownMenuItem(child: Text('Tümü')),
          for (final StaffUser user in _users)
            DropdownMenuItem(
              value: user.id,
              child: Text(user.fullName, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => _filter(() => _userId = value),
      ),
      DropdownButtonFormField<AuditModule?>(
        key: const ValueKey('module'),
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Bölüm'),
        items: [
          const DropdownMenuItem(child: Text('Tümü')),
          for (final AuditModule module in AuditModule.values)
            DropdownMenuItem(value: module, child: Text(module.label)),
        ],
        onChanged: (value) => _filter(() => _module = value),
      ),
      DateTimeField(
        label: 'Başlangıç',
        hasTime: false,
        value: _from,
        initialDate: _to ?? TurkeyTime.now(),
        firstDate: _firstDate,
        onChanged: (value) => _filter(() {
          _from = value;
          if (_to != null && _to!.isBefore(value)) _to = value;
        }),
        onCleared: () => _filter(() => _from = null),
      ),
      DateTimeField(
        label: 'Bitiş',
        hasTime: false,
        value: _to,
        initialDate: _from ?? TurkeyTime.now(),
        firstDate: _firstDate,
        onChanged: (value) => _filter(() {
          _to = value;
          if (_from != null && _from!.isAfter(value)) _from = value;
        }),
        onCleared: () => _filter(() => _to = null),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final int columns = constraints.maxWidth >= 520 ? 2 : 1;
        final double width =
            (constraints.maxWidth - AppSpacing.md * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final Widget field in fields)
              SizedBox(width: width, child: field),
          ],
        );
      },
    );
  }
}

class _AuditLogRow extends StatelessWidget {
  const _AuditLogRow(this.item);

  final AuditLog item;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final (IconData icon, Color color) = switch (item.action) {
      AuditAction.created => (Icons.add_circle_outline, palette.success),
      AuditAction.updated => (Icons.edit_outlined, palette.accent),
      AuditAction.imported => (Icons.upload_file_outlined, palette.accent),
      AuditAction.published => (Icons.public, palette.success),
      AuditAction.unpublished => (Icons.public_off, palette.warning),
      AuditAction.deleted => (Icons.delete_outline, palette.error),
      AuditAction.sent => (Icons.send_outlined, palette.accent),
      AuditAction.viewed => (Icons.visibility_outlined, palette.textSecondary),
      AuditAction.passwordReset || AuditAction.passwordChanged => (
          Icons.key_outlined,
          palette.warning
        ),
      AuditAction.signedIn => (Icons.login, palette.textSecondary),
      AuditAction.signInFailed => (Icons.block, palette.error),
    };

    return PanelCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.userName, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(item.description),
                if (item.detail != null)
                  Text(item.detail!, style: textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  DateFormatter.dateTime(item.createdAt),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
