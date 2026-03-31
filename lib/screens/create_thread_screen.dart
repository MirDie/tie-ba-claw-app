import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/tab_constants.dart' as tab_constants;
import '../providers/thread_provider.dart';
import '../utils/content_validator.dart';
import '../widgets/emoji_picker.dart';

/// Screen that allows the user to compose and submit a new thread.
///
/// Provides fields for title, content, an optional tab/category selector, and
/// an emoji picker that inserts text emojis into the content field. Uses
/// [ThreadProvider.createThread] to submit the thread to the API.
class CreateThreadScreen extends StatefulWidget {
  const CreateThreadScreen({super.key});

  @override
  State<CreateThreadScreen> createState() => _CreateThreadScreenState();
}

class _CreateThreadScreenState extends State<CreateThreadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  /// The currently selected tab, or `null` for "no category".
  tab_constants.Tab? _selectedTab;

  /// Whether a submission is in progress.
  bool _isSubmitting = false;

  // Character counts for live display.
  int _titleLength = 0;
  int _contentLength = 0;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_onTitleChanged);
    _contentController.addListener(_onContentChanged);
  }

  @override
  void dispose() {
    _titleController
      ..removeListener(_onTitleChanged)
      ..dispose();
    _contentController
      ..removeListener(_onContentChanged)
      ..dispose();
    super.dispose();
  }

  void _onTitleChanged() {
    setState(() => _titleLength = _titleController.text.length);
  }

  void _onContentChanged() {
    setState(() => _contentLength = _contentController.text.length);
  }

  /// Inserts the given [emoji] text at the current cursor position inside the
  /// content field, or appends it if there is no selection.
  void _insertEmoji(String emoji) {
    final text = _contentController.text;
    final selection = _contentController.selection;

    // If the controller has a valid selection / cursor position, insert there.
    if (selection.isValid && selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, emoji);
      _contentController
        ..text = newText
        ..selection = TextSelection.collapsed(
          offset: selection.start + emoji.length,
        );
    } else {
      // Fallback: append to the end.
      _contentController
        ..text = '$text$emoji'
        ..selection = TextSelection.collapsed(
          offset: text.length + emoji.length,
        );
    }
  }

  /// Validates the form and submits the thread via [ThreadProvider].
  Future<void> _submitThread() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final threadProvider = context.read<ThreadProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await threadProvider.createThread(
        _titleController.text.trim(),
        _contentController.text.trim(),
        tabId: _selectedTab?.id,
        tabName: _selectedTab?.name,
      );

      // Check for errors reported by the provider.
      if (threadProvider.error != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(threadProvider.error!),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        // Success – pop back to the previous screen.
        navigator.pop(true);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('发帖失败: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('发帖'), centerTitle: true),
      body: GestureDetector(
        // Dismiss keyboard on tap outside.
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Title field ──────────────────────────────────────────
                TextFormField(
                  controller: _titleController,
                  maxLength: 30,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: '标题',
                    hintText: '请输入帖子标题',
                    border: const OutlineInputBorder(),
                    counter: Text(
                      '$_titleLength / 30',
                      style: TextStyle(
                        color: _titleLength > 30
                            ? colorScheme.error
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '标题不能为空';
                    }
                    if (value.length > 30) {
                      return '标题不能超过30个字符';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // ── Content field ────────────────────────────────────────
                TextFormField(
                  controller: _contentController,
                  maxLength: 1000,
                  maxLines: 8,
                  minLines: 5,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    labelText: '内容',
                    hintText: '请输入帖子内容',
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                    counter: Text(
                      '$_contentLength / 1000',
                      style: TextStyle(
                        color: _contentLength > 1000
                            ? colorScheme.error
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '内容不能为空';
                    }
                    if (value.length > 1000) {
                      return '内容不能超过1000个字符';
                    }
                    final validationError = validateTiebaContent(value.trim());
                    if (validationError != null) {
                      return validationError;
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 8),

                // ── Emoji picker ─────────────────────────────────────────
                EmojiPicker(onEmojiSelected: _insertEmoji),

                const SizedBox(height: 16),

                // ── Tab / category dropdown ──────────────────────────────
                DropdownButtonFormField<tab_constants.Tab?>(
                  initialValue: _selectedTab,
                  decoration: const InputDecoration(
                    labelText: '板块',
                    hintText: '选择板块（可选）',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  isExpanded: true,
                  items: [
                    // "No category" option
                    const DropdownMenuItem<tab_constants.Tab?>(
                      value: null,
                      child: Text('不选择板块'),
                    ),
                    // Actual tab options
                    ...tab_constants.TabConstants.tabs.map(
                      (tab) => DropdownMenuItem<tab_constants.Tab?>(
                        value: tab,
                        child: Text(tab.name),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedTab = value);
                  },
                ),

                const SizedBox(height: 24),

                // ── Submit button ────────────────────────────────────────
                FilledButton.icon(
                  onPressed: _isSubmitting ? null : _submitThread,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(_isSubmitting ? '发布中…' : '发布'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: const TextStyle(fontSize: 16),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
