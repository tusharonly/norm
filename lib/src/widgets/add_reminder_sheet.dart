import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/reminder_model.dart';
import 'package:norm/src/utils/toast.dart';
import 'package:norm/src/widgets/connected_buttons.dart';
import 'package:norm/src/widgets/input_section.dart';
import 'package:uuid/uuid.dart';

class AddReminderSheet extends StatefulWidget {
  const AddReminderSheet({super.key});

  @override
  State<AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<AddReminderSheet> {
  TimeOfDay selectedTime = TimeOfDay.fromDateTime(
    DateTime.now().add(Duration(minutes: 1)),
  );
  Set<int> selectedDays = {1, 2, 3, 4, 5, 6, 7};

  final List<String> dayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );

    if (picked != null) {
      setState(() => selectedTime = picked);
    }
  }

  void _toggleDay(int day) {
    setState(() {
      if (selectedDays.contains(day)) {
        selectedDays.remove(day);
      } else {
        selectedDays.add(day);
      }
    });
  }

  void _saveReminder() {
    if (selectedDays.isEmpty) {
      Toast.error(context, 'Please select at least one day');
      return;
    }

    final hourOfPeriod = selectedTime.hourOfPeriod;
    final period = selectedTime.period;
    final minute = selectedTime.minute;

    int hour24;
    if (period == DayPeriod.am) {
      hour24 = hourOfPeriod == 12 ? 0 : hourOfPeriod;
    } else {
      hour24 = hourOfPeriod == 12 ? 12 : hourOfPeriod + 12;
    }

    final reminder = ReminderModel(
      id: const Uuid().v4(),
      hour: hour24,
      minute: minute,
      selectedDays: selectedDays.toList()..sort(),
    );

    Navigator.of(context).pop(reminder);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add reminder',
              style: theme.textTheme.headlineSmallEmphasized,
            ),
            const SizedBox(height: 20),
            Material(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _selectTime,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedTime.format(context),
                          style: theme.textTheme.displaySmallEmphasized
                              ?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                        ),
                      ),
                      Icon(
                        Symbols.schedule_rounded,
                        color: colors.onPrimaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            InputSection(
              title: 'Days',
              child: ConnectedButtons(
                multiSelect: true,
                options: {
                  for (final (index, name) in dayNames.indexed) index + 1: name,
                },
                selected: selectedDays,
                onPressed: _toggleDay,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton(
              style: FilledButton.styleFrom(
                sizeVariant: ButtonSizeVariant.medium,
              ),
              onPressed: selectedDays.isEmpty ? null : _saveReminder,
              child: const Text('Add reminder'),
            ),
          ],
        ),
      ),
    );
  }
}
