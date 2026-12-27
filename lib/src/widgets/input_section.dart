import 'package:material_ui/material_ui.dart';

class InputSection extends StatelessWidget {
  const InputSection({super.key, this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Text(
              title!,
              style: theme.textTheme.titleSmallEmphasized?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        child,
      ],
    );
  }
}
