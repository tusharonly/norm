import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/models/reminder_model.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/router.dart';
import 'package:norm/src/services/notification_service.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/utils/toast.dart';
import 'package:norm/src/widgets/add_reminder_sheet.dart';
import 'package:norm/src/widgets/color_picker_row.dart';
import 'package:norm/src/widgets/connected_buttons.dart';
import 'package:norm/src/widgets/habit_row.dart';
import 'package:norm/src/widgets/input_section.dart';
import 'package:norm/src/widgets/reminder_card.dart';
import 'package:norm/src/widgets/shape_picker.dart';
import 'package:norm/src/widgets/text_field.dart';
import 'package:norm/src/widgets/tile_group.dart';
import 'package:provider/provider.dart';

class CreateOrEditHabitPage extends StatefulWidget {
  const CreateOrEditHabitPage({super.key, this.habit});

  final HabitModel? habit;

  @override
  State<CreateOrEditHabitPage> createState() => _CreateOrEditHabitPageState();
}

class _CreateOrEditHabitPageState extends State<CreateOrEditHabitPage> {
  Color selectedColor = AppColors.habitColors.first.color;
  HabitShape selectedShape = HabitShape.cookie;

  String habitName = '';
  String habitDescription = '';
  HabitInterval selectedInterval = HabitInterval.daily;
  int targetFrequency = 1;
  List<ReminderModel> reminders = [];

  late TextEditingController nameController;
  late TextEditingController descriptionController;

  void createHabit() {
    Haptics.success();
    context.read<HabitsProvider>().createHabit(
      name: habitName.trim(),
      color: selectedColor,
      shape: selectedShape,
      description: habitDescription.trim(),
      interval: selectedInterval,
      targetFrequency: targetFrequency,
      reminders: reminders,
    );
    AppRouter.pop();
  }

  void editHabit() {
    Haptics.success();
    context.read<HabitsProvider>().editHabit(
      widget.habit!.copyWith(
        name: habitName.trim(),
        description: habitDescription.trim(),
        color: selectedColor,
        shape: selectedShape,
        interval: selectedInterval,
        targetFrequency: targetFrequency,
        reminders: reminders,
      ),
    );
    AppRouter.pop();
  }

  void deleteHabit() {
    Haptics.click();
    context.read<HabitsProvider>().deleteHabit(widget.habit!.id);
    AppRouter.pop(true);
  }

  void showDeleteConfirmationDialog(BuildContext context) => showDialog(
    context: context,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return AlertDialog(
        icon: Icon(Symbols.delete_rounded, color: colors.error),
        title: Text(
          'Delete habit?',
          style: Theme.of(context).textTheme.headlineSmallEmphasized,
        ),
        content: Text(
          '"${widget.habit!.name}" and its history will be deleted. This can\'t be undone.',
        ),
        actions: [
          TextButton(onPressed: AppRouter.pop, child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () {
              AppRouter.pop(true);
              deleteHabit();
            },
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );

  void selectInterval(HabitInterval interval) {
    if (interval == selectedInterval) return;
    setState(() {
      selectedInterval = interval;
      targetFrequency = switch (interval) {
        HabitInterval.daily => 1,
        HabitInterval.weekly => 3,
        HabitInterval.monthly => 10,
      };
    });
  }

  void changeFrequency(int change) {
    Haptics.select();
    setState(() => targetFrequency += change);
  }

  void removeReminder(ReminderModel reminder) {
    Haptics.click();
    setState(() => reminders.remove(reminder));
  }

  Future<void> addReminder(BuildContext context) async {
    final permissionsGranted = await NotificationService().requestPermissions();
    if (!context.mounted) return;

    if (!permissionsGranted) {
      Toast.error(
        context,
        'Notification permissions are required for reminders',
      );
      return;
    }

    final reminder = await showModalBottomSheet<ReminderModel>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const AddReminderSheet(),
    );
    if (reminder != null && mounted) {
      Haptics.success();
      setState(() => reminders.add(reminder));
    }
  }

  /// The habit as it will look in the list, with today ticked off.
  HabitModel get preview =>
      (widget.habit ??
              HabitModel(id: '', name: '', color: selectedColor, order: 0))
          .copyWith(
            name: habitName.trim().isEmpty ? 'Your habit' : habitName.trim(),
            color: selectedColor,
            shape: selectedShape,
            interval: selectedInterval,
            targetFrequency: targetFrequency,
          )
          .withCompletion(DateTime.now(), completed: true);

  @override
  void initState() {
    if (widget.habit != null) {
      habitName = widget.habit!.name;
      habitDescription = widget.habit!.description;
      selectedColor = widget.habit!.color;
      selectedShape = widget.habit!.shape;
      selectedInterval = widget.habit!.interval;
      targetFrequency = widget.habit!.targetFrequency;
      reminders = List.from(widget.habit!.reminders);
    }

    nameController = TextEditingController(text: habitName);
    descriptionController = TextEditingController(text: habitDescription);

    super.initState();
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The page takes on the colour of the habit.
    return AnimatedTheme(
      data: AppTheme.seeded(Theme.of(context).brightness, selectedColor),
      child: Builder(builder: _buildPage),
    );
  }

  Widget _buildPage(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.habit != null;
    final canSave = habitName.trim().isNotEmpty;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Symbols.close_rounded),
            onPressed: AppRouter.pop,
          ),
          title: Text(
            isEditing ? 'Edit habit' : 'New habit',
            style: theme.textTheme.headlineSmallEmphasized,
          ),
          actions: [
            if (isEditing)
              IconButton.filledTonal(
                tooltip: 'Delete habit',
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.errorContainer,
                  foregroundColor: theme.colorScheme.onErrorContainer,
                ),
                icon: const Icon(Symbols.delete_rounded),
                onPressed: () => showDeleteConfirmationDialog(context),
              ),
            const SizedBox(width: 12),
          ],
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  children: [
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: TileGroup(
                          color: theme.colorScheme.surfaceContainerHigh,
                          children: [HabitRow(habit: preview)],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    InputSection(
                      title: 'Name',
                      child: AppTextField(
                        hint: 'e.g. Running',
                        controller: nameController,
                        onChanged: (name) => setState(() => habitName = name),
                      ),
                    ),
                    const SizedBox(height: 24),
                    InputSection(
                      title: 'Description',
                      child: AppTextField(
                        hint: 'e.g. Run 5 km',
                        controller: descriptionController,
                        onChanged: (description) =>
                            setState(() => habitDescription = description),
                      ),
                    ),
                    const SizedBox(height: 24),
                    InputSection(
                      title: 'Color',
                      child: TileGroup(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: ColorPickerRow(
                              onColorSelected: (color) =>
                                  setState(() => selectedColor = color),
                              selectedColor: selectedColor,
                              shape: selectedShape,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    InputSection(
                      title: 'Shape',
                      child: TileGroup(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: ShapePicker(
                              onShapeSelected: (shape) =>
                                  setState(() => selectedShape = shape),
                              selectedShape: selectedShape,
                              color: selectedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    InputSection(
                      title: 'How often',
                      child: Column(
                        spacing: 8,
                        children: [
                          ConnectedButtons(
                            options: const {
                              HabitInterval.daily: 'Daily',
                              HabitInterval.weekly: 'Weekly',
                              HabitInterval.monthly: 'Monthly',
                            },
                            selected: {selectedInterval},
                            onPressed: selectInterval,
                          ),
                          if (selectedInterval != HabitInterval.daily)
                            _buildFrequency(context),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    InputSection(
                      title: 'Reminders',
                      child: TileGroup(
                        children: [
                          for (final reminder in reminders)
                            ReminderCard(
                              reminder: reminder,
                              onDelete: () => removeReminder(reminder),
                            ),
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 4,
                            ),
                            leading: Icon(
                              Symbols.notification_add_rounded,
                              color: theme.colorScheme.primary,
                            ),
                            title: Text(
                              'Add reminder',
                              style: theme.textTheme.titleMediumEmphasized,
                            ),
                            onTap: () => addReminder(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    sizeVariant: ButtonSizeVariant.medium,
                  ),
                  onPressed: canSave
                      ? (isEditing ? editHabit : createHabit)
                      : null,
                  child: Text(isEditing ? 'Save changes' : 'Create habit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFrequency(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isWeekly = selectedInterval == HabitInterval.weekly;
    final max = isWeekly ? 6 : 25;

    return TileGroup(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${targetFrequency == 1 ? 'time' : 'times'} per ${isWeekly ? 'week' : 'month'}',
                  style: text.titleMediumEmphasized,
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Fewer',
                icon: const Icon(Symbols.remove_rounded),
                onPressed: targetFrequency > 1
                    ? () => changeFrequency(-1)
                    : null,
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48),
                child: Text(
                  '$targetFrequency',
                  textAlign: TextAlign.center,
                  style: text.headlineSmallEmphasized,
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'More',
                icon: const Icon(Symbols.add_rounded),
                onPressed: targetFrequency < max
                    ? () => changeFrequency(1)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
