import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../theme/theme.dart';

/// A search field with a leading magnifier and a clear affordance. Built on a
/// stock [TextField] so it inherits the themed [InputDecoration]; the only
/// behaviour it adds is the clear button that appears once there's text.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    this.hint = 'Search',
    this.onChanged,
    this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextField(
          controller: controller,
          onChanged: onChanged,
          textCapitalization: TextCapitalization.none,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(HugeIcons.strokeRoundedSearch01, size: 20),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 44, minHeight: 44),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    icon: Icon(HugeIcons.strokeRoundedCancelCircle,
                        size: 18, color: c.textTertiary),
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                      onClear?.call();
                    },
                  ),
          ),
        );
      },
    );
  }
}
