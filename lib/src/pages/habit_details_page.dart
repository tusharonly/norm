import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/pages/create_or_edit_habit_page.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/router.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/widgets/activity_calender.dart';
import 'package:norm/src/widgets/streaks_card.dart';
import 'package:provider/provider.dart';

class HabitDetailsPage extends StatelessWidget {
  const HabitDetailsPage({super.key, required this.habit});

  final HabitModel habit;

  Future<void> _edit(BuildContext context, HabitModel habit) async {
    final deleted = await Navigator.of(context).push(
      AppRouter.route(
        CreateOrEditHabitPage(habit: habit),
        fullscreenDialog: true,
      ),
    );
    if (deleted == true && context.mounted) AppRouter.pop();
  }

  @override
  Widget build(BuildContext context) {
    final habit =
        context.watch<HabitsProvider>().habits[this.habit.id] ?? this.habit;
    final theme = AppTheme.seeded(Theme.of(context).brightness, habit.color);
    final text = Theme.of(context).textTheme;

    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Symbols.close_rounded),
            onPressed: AppRouter.pop,
          ),
          actions: [
            IconButton.filled(
              tooltip: 'Edit habit',
              // The app bar would give the icon its own colour.
              style: IconButton.styleFrom(
                foregroundColor: theme.colorScheme.onPrimary,
              ),
              icon: const Icon(Symbols.edit_rounded),
              onPressed: () => _edit(context, habit),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      habit.name,
                      style: text.headlineLargeEmphasized?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    if (habit.description.isNotEmpty)
                      Text(
                        habit.description,
                        style: text.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              StreaksCard(habit: habit),
              const SizedBox(height: 8),
              ActivityCalender(habit: habit),
            ],
          ),
        ),
      ),
    );
  }
}
