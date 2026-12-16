import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/tbf_store.dart';

class TbfLanguagePill extends StatelessWidget {
  final TbfStore store;
  final VoidCallback? onChanged;

  const TbfLanguagePill({
    super.key,
    required this.store,
    this.onChanged,
  });

  String get _activeCode => switch (store.lang) {
        'sw' => 'SW',
        'zh' => '中文',
        _ => 'EN',
      };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      initialValue: store.lang,
      onSelected: (code) async {
        await store.setLanguage(code);
        onChanged?.call();
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 6,
      color: TbfColors.surface,
      itemBuilder: (_) => [
        _langItem('en', 'English', store.lang == 'en'),
        _langItem('sw', 'Kiswahili', store.lang == 'sw'),
        _langItem('zh', '中文 (Chinese)', store.lang == 'zh'),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: TbfColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: TbfColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language_rounded, size: 15, color: TbfColors.primary),
            const SizedBox(width: 5),
            Text(
              _activeCode,
              style: TbfTheme.bodyStyle(
                size: 12,
                weight: FontWeight.w700,
                color: TbfColors.ink,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: TbfColors.muted),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _langItem(String value, String label, bool selected) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(
            selected ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 18,
            color: selected ? TbfColors.primary : TbfColors.muted,
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TbfTheme.bodyStyle(
              size: 13.5,
              weight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? TbfColors.primary : TbfColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
