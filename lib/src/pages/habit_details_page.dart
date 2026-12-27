import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/pages/create_or_edit_habit_page.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/router.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/widgets/activity_calender.dart';
import 'package:norm/src/widgets/streaks_card.dart';
import 'package:provider/provider.dart';

class HabitDetailsPage extends StatefulWidget {
  const HabitDetailsPage({super.key, required this.habit});

  final HabitModel habit;

  @override
  State<HabitDetailsPage> createState() => _HabitDetailsPageState();
}

class _HabitDetailsPageState extends State<HabitDetailsPage> {
  @override
  Widget build(BuildContext context) {
    final habit =
        context.watch<HabitsProvider>().habits[widget.habit.id] ?? widget.habit;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(habit.name),
          centerTitle: true,
          leading: IconButton(
            icon: Icon(LucideIcons.x, color: Colors.white),
            onPressed: () {
              AppRouter.pop();
            },
          ),

          actions: [
            IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
              ),
              icon: Icon(
                LucideIcons.pencilLine,
                color: Colors.black,
                size: 20,
              ),
              onPressed: () async {
                final result = await Navigator.of(context).push(
                  AppRouter.route(
                    CreateOrEditHabitPage(habit: habit),
                    fullscreenDialog: true,
                  ),
                );
                if (result == true && context.mounted) {
                  AppRouter.pop();
                }
              },
            ),
            SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  if (habit.description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        "Description: ${habit.description}",
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.secondaryTextColor,
                        ),
                      ),
                    ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 16.0),
                        child: Text(
                          "Activity",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryTextColor,
                          ),
                        ),
                      ),
                      ActivityCalender(habit: habit),
                      Padding(
                        padding: const EdgeInsets.only(left: 16.0),
                        child: Text(
                          "Streaks",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryTextColor,
                          ),
                        ),
                      ),
                      StreaksCard(habit: habit),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
