import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/pages/create_or_edit_habit_page.dart';
import 'package:norm/src/pages/habit_details_page.dart';
import 'package:norm/src/pages/settings_page.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/providers/settings_provider.dart';
import 'package:norm/src/router.dart';
import 'package:norm/src/widgets/add_button.dart';
import 'package:norm/src/widgets/habit_day_row.dart';
import 'package:norm/src/widgets/habit_history_tile.dart';
import 'package:norm/src/widgets/habit_row.dart';
import 'package:norm/src/widgets/home_toolbar.dart';
import 'package:norm/src/widgets/tile_group.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      context.read<HabitsProvider>().reloadHabits();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitsProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Text(
          'Habits',
          style: Theme.of(
            context,
          ).textTheme.headlineLargeEmphasized,
        ),
        actions: [
          IconButton.filledTonal(
            tooltip: 'Settings',
            onPressed: () => AppRouter.push(const SettingsPage()),
            icon: const Icon(Symbols.settings_rounded),
          ),
          const SizedBox(width: 12),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          // Without habits, all views look the same.
          if (provider.habits.isNotEmpty)
            HomeToolbar(
              selected: settings.homeView,
              onSelected: settings.setHomeView,
            ),
          AddButton(
            tooltip: 'New habit',
            onPressed: () => AppRouter.push(
              const CreateOrEditHabitPage(),
              fullscreenDialog: true,
            ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: provider.habits.isEmpty
            ? const _EmptyState()
            : _HabitList(provider: provider),
      ),
    );
  }
}

class _HabitList extends StatefulWidget {
  const _HabitList({required this.provider});

  final HabitsProvider provider;

  @override
  State<_HabitList> createState() => _HabitListState();
}

class _HabitListState extends State<_HabitList> {
  /// Where the dragged habit was last dropped, or null while it is held.
  int? _dropIndex;

  @override
  Widget build(BuildContext context) {
    final view = context.watch<SettingsProvider>().homeView;

    final habits = widget.provider.habits.values.toList();
    const spacing = EdgeInsets.only(bottom: TileGroup.spacing);

    return CustomScrollView(
      // Each view starts at the top.
      key: ValueKey(view),
      slivers: [
        if (view == HomeView.week)
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
            sliver: SliverToBoxAdapter(child: _WeekHeader()),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            12,
            8,
            12,
            // Leaves room to scroll the last habit clear of the toolbar.
            MediaQuery.paddingOf(context).bottom + 104,
          ),
          sliver: SliverTileGroup(
            sliver: SliverReorderableList(
              onReorderStart: (_) {
                _dropIndex = null;
                Haptics.lift();
              },
              onReorderEnd: (index) {
                _dropIndex = index;
                Haptics.tap();
              },
              onReorderItem: (oldIndex, newIndex) =>
                  widget.provider.moveHabit(habits[oldIndex].id, newIndex),
              proxyDecorator: (_, index, animation) => AnimatedBuilder(
                animation: animation,
                builder: (_, _) {
                  // The drop index still counts the habit at its old place.
                  final drop = _dropIndex ?? index;
                  return Padding(
                    padding: spacing,
                    child: GroupedTile(
                      borderRadius: TileGroup.borderRadiusAt(
                        drop > index ? drop - 1 : drop,
                        habits.length,
                      ),
                      lift: Curves.easeInOut.transform(animation.value),
                      child: _buildHabit(view, habits[index]),
                    ),
                  );
                },
              ),
              itemCount: habits.length,
              itemBuilder: (_, index) => ReorderableDelayedDragStartListener(
                key: ValueKey(habits[index].id),
                index: index,
                child: Padding(
                  padding: spacing,
                  child: GroupedTile(child: _buildHabit(view, habits[index])),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHabit(HomeView view, HabitModel habit) {
    void onTap() => AppRouter.push(
      HabitDetailsPage(habit: habit),
      fullscreenDialog: true,
    );
    void onToggle(DateTime date) =>
        widget.provider.toggleHabitDone(id: habit.id, date: date);

    return switch (view) {
      HomeView.day => HabitDayRow(
        habit: habit,
        onTap: onTap,
        onToggle: onToggle,
      ),
      HomeView.week => HabitRow(
        habit: habit,
        onTap: onTap,
        onToggle: onToggle,
      ),
      HomeView.history => HabitHistoryTile(
        habit: habit,
        onTap: onTap,
        onToggle: onToggle,
      ),
    };
  }
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ExcludeSemantics(
      child: WeekGridRow(
        leading: const SizedBox(),
        dayBuilder: (date, isToday) => Container(
          height: 32,
          alignment: Alignment.center,
          decoration: isToday
              ? ShapeDecoration(
                  color: colors.primary,
                  shape: MaterialShapeBorder(shape: MaterialShapes.circle),
                )
              : null,
          child: Text(
            DateFormat.E().format(date)[0],
            textScaler: TextScaler.noScaling,
            style: theme.textTheme.labelLargeEmphasized?.copyWith(
              color: isToday ? colors.onPrimary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 120),
        child: Column(
          children: [
            Container(
              width: 160,
              height: 160,
              decoration: ShapeDecoration(
                color: colors.primaryContainer,
                shape: MaterialShapeBorder(shape: MaterialShapes.cookie9Sided),
              ),
              child: Icon(
                Symbols.psychiatry_rounded,
                size: 72,
                fill: 1,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Start with one habit',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMediumEmphasized,
            ),
            const SizedBox(height: 8),
            Text(
              'Add something small you want to do regularly, then tick it off here each day.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
