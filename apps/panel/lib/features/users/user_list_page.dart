import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../auth/panel_user.dart';
import 'staff_user.dart';
import 'user_repository.dart';

class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  late final UserRepository _repository = context.read<UserRepository>();

  List<StaffUser>? _users;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repository.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _repository.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final List<StaffUser> users = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _users = users;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<StaffUser> visible = [
      for (final StaffUser user in _users ?? const [])
        if (SearchText.normalize('${user.fullName} ${user.email}')
            .contains(_query))
          user,
    ];

    return PanelScaffold(
      title: 'Kullanıcılar',
      section: PanelRoutes.users,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(PanelRoutes.newUser),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Yeni kullanıcı'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Kullanıcılar içinde ara…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => _query = SearchText.normalize(value)),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _load)
            else if (_users == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (visible.isEmpty)
              const StatusMessage(text: 'Aramanıza uygun kullanıcı bulunamadı.')
            else
              for (final StaffUser user in visible) _UserRow(user),
          ],
        ),
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow(this.user);

  final StaffUser user;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final (String status, Color color) = switch (user) {
      StaffUser(isActive: false) => ('Pasif', palette.error),
      StaffUser(mustChangePassword: true) => (
          'Geçici şifresini değiştirmedi',
          palette.warning,
        ),
      _ => ('Aktif', palette.success),
    };

    return PanelCard(
      onTap: () => context.go(PanelRoutes.user(user.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(user.fullName, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.md,
            children: [
              Text(user.email, style: textTheme.bodySmall),
              Text(
                [for (final PanelRole role in user.roles) role.label]
                    .join(', '),
                style: textTheme.bodySmall,
              ),
              Text(status, style: textTheme.bodySmall?.copyWith(color: color)),
            ],
          ),
        ],
      ),
    );
  }
}
