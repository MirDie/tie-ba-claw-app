import 'package:flutter/material.dart';

import '../constants/tab_constants.dart';

/// A reusable widget that displays a toggleable grid of text emojis.
///
/// When an emoji is tapped, the [onEmojiSelected] callback is invoked with the
/// emoji string. The grid can be shown or hidden via an internal toggle button.
class EmojiPicker extends StatefulWidget {
  /// Called when the user taps an emoji in the grid.
  final ValueChanged<String> onEmojiSelected;

  const EmojiPicker({super.key, required this.onEmojiSelected});

  @override
  State<EmojiPicker> createState() => _EmojiPickerState();
}

class _EmojiPickerState extends State<EmojiPicker> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Toggle button
        TextButton.icon(
          onPressed: () => setState(() => _isExpanded = !_isExpanded),
          icon: Icon(
            _isExpanded
                ? Icons.emoji_emotions
                : Icons.emoji_emotions_outlined,
            size: 20,
          ),
          label: Text(_isExpanded ? '收起表情' : '插入表情'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            visualDensity: VisualDensity.compact,
          ),
        ),

        // Emoji grid
        if (_isExpanded)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.outlineVariant,
                width: 0.5,
              ),
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.8,
              ),
              itemCount: TabConstants.textEmojis.length,
              itemBuilder: (context, index) {
                final emoji = TabConstants.textEmojis[index];
                // Extract the display name between '#(' and ')'
                final displayName = emoji.length > 3
                    ? emoji.substring(2, emoji.length - 1)
                    : emoji;

                return Material(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: () => widget.onEmojiSelected(emoji),
                    borderRadius: BorderRadius.circular(8),
                    child: Center(
                      child: Text(
                        displayName,
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
