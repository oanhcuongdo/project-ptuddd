import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/app_database.dart';
import '../scoring/rate.dart';

/// Lets learners share one device while keeping their profile and history separate.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _colors = <int>[
    0xFF6750A4,
    0xFF006A60,
    0xFF9C4146,
    0xFF405F91,
    0xFF795900,
  ];

  late Future<List<(User, Stats)>> _users = _loadProfiles();

  Future<List<(User, Stats)>> _loadProfiles() async {
    final db = context.read<AppState>().db;
    return [
      for (final user in await db.users()) (user, await db.stats(user.id)),
    ];
  }

  void _reload() => setState(() => _users = _loadProfiles());

  Future<(String, int)?> _editDialog({User? user}) async {
    final name = TextEditingController(text: user?.name ?? '');
    var color = user?.avatarColor ?? _colors.first;
    final result = await showDialog<(String, int)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(user == null ? 'Thêm học viên' : 'Sửa hồ sơ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Tên học viên'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in _colors)
                    ChoiceChip(
                      label: CircleAvatar(
                        backgroundColor: Color(option),
                        radius: 10,
                      ),
                      selected: option == color,
                      onSelected: (_) => setDialogState(() => color = option),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, (name.text, color)),
              child: Text(user == null ? 'Tạo' : 'Lưu'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    return result;
  }

  Future<void> _create() async {
    final value = await _editDialog();
    if (value == null || value.$1.trim().isEmpty || !mounted) return;
    final state = context.read<AppState>();
    try {
      final user = await state.db.createUser(
        value.$1.trim(),
        avatarColor: value.$2,
      );
      await state.selectUser(user);
      _reload();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không tạo được hồ sơ. Hãy kiểm tra tên trùng.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _edit(User user) async {
    final value = await _editDialog(user: user);
    if (value == null || value.$1.trim().isEmpty || !mounted) return;
    final state = context.read<AppState>();
    try {
      final updated = await state.db.updateProfile(
        user,
        name: value.$1,
        avatarColor: value.$2,
      );
      if (state.user?.id == user.id) await state.selectUser(updated);
      _reload();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không cập nhật được hồ sơ. Hãy kiểm tra tên trùng.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _delete(User user) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Xóa hồ sơ ${user.name}?'),
        content: const Text(
          'Lịch sử luyện tập của học viên này cũng sẽ bị xóa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    final state = context.read<AppState>();
    await state.db.deleteUser(user.id);
    if (state.user?.id == user.id) await state.selectUser(null);
    _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chọn học viên')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _create,
      icon: const Icon(Icons.person_add),
      label: const Text('Thêm học viên'),
    ),
    body: FutureBuilder<List<(User, Stats)>>(
      future: _users,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Không tải được hồ sơ học viên.'));
        }
        final users = snapshot.data;
        if (users == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (users.isEmpty) {
          return const Center(
            child: Text('Chưa có học viên. Hãy thêm hồ sơ để bắt đầu.'),
          );
        }
        return ListView(
          children: [
            for (final (user, stats) in users)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(user.avatarColor),
                  child: Text(user.name[0].toUpperCase()),
                ),
                title: Text(user.name),
                subtitle: Text(
                  'Mục tiêu ${user.dailyGoalMinutes} phút/ngày\n'
                  '${stats.rate == null ? 'Cần thêm ${minAttemptsForRate - stats.attempts} lượt để xếp hạng' : '${stats.rate!.level.label} · Rate ${stats.rate!.value.toStringAsFixed(2)}'}',
                ),
                isThreeLine: true,
                onTap: () => context.read<AppState>().selectUser(user),
                trailing: Wrap(
                  children: [
                    IconButton(
                      tooltip: 'Sửa hồ sơ',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _edit(user),
                    ),
                    IconButton(
                      tooltip: 'Xóa hồ sơ',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(user),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
