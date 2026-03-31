import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/api_service.dart';

/// Settings screen with nickname modification, about info, and logout.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameController = TextEditingController();
  bool _isSavingName = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleModifyName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showSnackBar('请输入昵称', isError: true);
      return;
    }

    // Simple validation: at most 9 CJK characters (or 18 ASCII as rough check).
    if (name.runes.length > 9) {
      _showSnackBar('昵称最多 9 个字符', isError: true);
      return;
    }

    setState(() => _isSavingName = true);

    try {
      final token = context.read<AuthProvider>().token;
      if (token == null) {
        _showSnackBar('未登录，请重新登录', isError: true);
        return;
      }

      final apiService = ApiService(token);
      await apiService.modifyName(name: name);

      if (mounted) {
        _nameController.clear();
        _showSnackBar('昵称修改成功');
      }
    } on TiebaApiException catch (e) {
      if (mounted) _showSnackBar(e.message, isError: true);
    } catch (e) {
      if (mounted) _showSnackBar('修改失败：$e', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingName = false);
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出登录'),
        content: const Text('确定要退出当前账号吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: isError
            ? colorScheme.error
            : colorScheme.inverseSurface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        backgroundColor: colorScheme.surface,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // ==================================================================
          // Section: Modify Nickname
          // ==================================================================
          _SectionHeader(title: '修改昵称', icon: Icons.edit_outlined),
          const SizedBox(height: 8),
          Card(
            color: colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '设置新的贴吧昵称',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: '请输入新昵称',
                      helperText: '最多 9 个中文字符',
                      helperStyle: textTheme.bodySmall?.copyWith(
                        color: colorScheme.outline,
                      ),
                      prefixIcon: Icon(
                        Icons.person_outline_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      counterText: '',
                    ),
                    maxLength: 9,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _handleModifyName(),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: _isSavingName ? null : _handleModifyName,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isSavingName
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text('保存昵称'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          // ==================================================================
          // Section: About
          // ==================================================================
          _SectionHeader(title: '关于', icon: Icons.info_outline_rounded),
          const SizedBox(height: 8),
          Card(
            color: colorScheme.surfaceContainerLow,
            child: Column(
              children: [
                _AboutTile(
                  leading: Icons.apps_rounded,
                  title: '应用名称',
                  trailing: '贴吧',
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                _AboutTile(
                  leading: Icons.tag_rounded,
                  title: '版本号',
                  trailing: '1.0.0',
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                _AboutTile(
                  leading: Icons.code_rounded,
                  title: '基于',
                  trailing: 'Tieba-Claw API',
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                _AboutTile(
                  leading: Icons.flutter_dash_rounded,
                  title: '框架',
                  trailing: 'Flutter & Material 3',
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),

          // ==================================================================
          // Logout Button
          // ==================================================================
          OutlinedButton.icon(
            onPressed: _handleLogout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('退出登录'),
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.error,
              side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helper widgets
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w500,
            color: colorScheme.primary,
          ),
        ),
      ],
    );
  }
}

class _AboutTile extends StatelessWidget {
  final IconData leading;
  final String title;
  final String trailing;

  const _AboutTile({
    required this.leading,
    required this.title,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(leading, size: 22, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            trailing,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
