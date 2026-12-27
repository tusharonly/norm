import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/reminder_model.dart';

/// A reminder, to be shown in a TileGroup.
class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.onDelete,
  });

  final ReminderModel reminder;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
      title: Text(
        reminder.timeString,
        style: theme.textTheme.titleLargeEmphasized,
      ),
      subtitle: Text(reminder.daysString),
      trailing: IconButton(
        tooltip: 'Remove reminder',
        icon: Icon(Symbols.delete_rounded, color: theme.colorScheme.error),
        iconSize: 20,
        onPressed: onDelete,
      ),
    );
  }
}
