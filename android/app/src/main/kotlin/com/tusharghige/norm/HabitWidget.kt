package com.tusharghige.norm

import android.content.Context
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.compositeOver
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.Action
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionParametersOf
import androidx.glance.action.actionStartActivity
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.itemsIndexed
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.state.GlanceStateDefinition
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.math.ceil
import kotlin.math.floor
import java.time.format.TextStyle as DayNameStyle

/** The last days of the habits picked for it, which can be ticked off. */
class HabitWidget : GlanceAppWidget() {

    // CRITICAL: Required for home_widget to update the widget
    // See: https://docs.page/abausg/home_widget/setup/android
    override val stateDefinition: GlanceStateDefinition<*>
        get() = HomeWidgetGlanceStateDefinition()

    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val appWidgetId = GlanceAppWidgetManager(context).getAppWidgetId(id)
        provideContent {
            WidgetContent(
                WidgetStore(currentState<HomeWidgetGlanceState>().preferences),
                appWidgetId,
            )
        }
    }

    @Composable
    private fun WidgetContent(store: WidgetStore, appWidgetId: Int) {
        val context = LocalContext.current
        val openApp = actionStartActivity<MainActivity>()
        val pickHabits =
            actionStartActivity(HabitWidgetConfigureActivity.intent(context, appWidgetId))

        val all = store.habits()
        val picked = store.picked(appWidgetId)
        val habits = all?.filter { picked == null || it.id in picked }

        Box(
            modifier = GlanceModifier
                .fillMaxSize()
                .appWidgetBackground()
                .background(ImageProvider(R.drawable.widget_background))
                .cornerRadius(28.dp)
                .padding(PADDING)
                .clickable(openApp),
            contentAlignment = Alignment.Center,
        ) {
            when {
                all == null -> Message(R.string.widget_not_synced, openApp)
                all.isEmpty() -> Message(R.string.widget_no_habits, openApp)
                habits.isNullOrEmpty() -> Message(R.string.widget_none_picked, pickHabits)
                else -> HabitGrid(habits, pickHabits)
            }
        }
    }

    @Composable
    private fun HabitGrid(habits: List<WidgetHabit>, pickHabits: Action) {
        val today = LocalDate.now()
        // As many days as fit next to the names, up to a week.
        val gridWidth = LocalSize.current.width - PADDING * 2 - ROW_START - ROW_END
        val daysWidth = gridWidth - (gridWidth * 0.42f).coerceIn(56.dp, 104.dp)
        val dayCount = (daysWidth / MIN_DAY_WIDTH).toInt().coerceIn(1, 7)
        val dayWidth = minOf(daysWidth / dayCount, 34.dp)
        val nameWidth = gridWidth - dayWidth * dayCount
        val days = (dayCount - 1L downTo 0L).map { today.minusDays(it) }
        val rowHeight = rowHeight(habits.size)

        Column(modifier = GlanceModifier.fillMaxSize()) {
            Row(
                modifier = GlanceModifier
                    .fillMaxWidth()
                    .padding(start = ROW_START, end = ROW_END, bottom = HEADER_GAP),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(modifier = GlanceModifier.width(nameWidth)) {
                    Box(
                        modifier = GlanceModifier
                            .size(HEADER_HEIGHT)
                            .cornerRadius(16.dp)
                            .clickable(pickHabits),
                        contentAlignment = Alignment.CenterStart,
                    ) {
                        Image(
                            provider = ImageProvider(R.drawable.ic_edit),
                            contentDescription =
                                LocalContext.current.getString(R.string.widget_edit),
                            modifier = GlanceModifier.size(16.dp),
                            colorFilter = ColorFilter.tint(themed(R.color.on_surface_variant)),
                        )
                    }
                }
                for (day in days) DayName(day, day == today, dayWidth)
            }
            LazyColumn(modifier = GlanceModifier.fillMaxWidth().defaultWeight()) {
                itemsIndexed(habits) { index, habit ->
                    // The gap is part of the item, as lists can't have one.
                    val gap = if (index == habits.lastIndex) 0.dp else ROW_GAP
                    Box(modifier = GlanceModifier.fillMaxWidth().padding(bottom = gap)) {
                        HabitRow(
                            habit,
                            days,
                            nameWidth,
                            dayWidth,
                            rowHeight,
                            tile(index, habits.size),
                        )
                    }
                }
            }
        }
    }

    /** Stretches the rows that fit, so they end where the widget does. */
    @Composable
    private fun rowHeight(habitCount: Int): Dp {
        val height = LocalSize.current.height - PADDING * 2 - HEADER_HEIGHT - HEADER_GAP
        val fitting = ((height + ROW_GAP) / (MIN_ROW_HEIGHT + ROW_GAP)).toInt()
        val count = fitting.coerceIn(1, habitCount)
        // In whole pixels, as rounding up would make the list scroll.
        val density = LocalContext.current.resources.displayMetrics.density
        val gaps = ceil(ROW_GAP.value * density) * (count - 1)
        val pixels = floor((height.value * density - gaps) / count)
        return (pixels / density).dp.coerceAtLeast(MIN_ROW_HEIGHT)
    }

    @Composable
    private fun DayName(day: LocalDate, isToday: Boolean, width: Dp) {
        Box(
            modifier = GlanceModifier.width(width).height(HEADER_HEIGHT),
            contentAlignment = Alignment.Center,
        ) {
            if (isToday) {
                Image(
                    provider = ImageProvider(R.drawable.habit_shape_circle),
                    contentDescription = null,
                    modifier = GlanceModifier.size(26.dp),
                    colorFilter = ColorFilter.tint(themed(R.color.primary)),
                )
            }
            Text(
                text = day.dayOfWeek.getDisplayName(DayNameStyle.NARROW, Locale.ENGLISH),
                style = TextStyle(
                    color = themed(if (isToday) R.color.on_primary else R.color.on_surface_variant),
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold,
                ),
            )
        }
    }

    @Composable
    private fun HabitRow(
        habit: WidgetHabit,
        days: List<LocalDate>,
        nameWidth: Dp,
        dayWidth: Dp,
        height: Dp,
        tile: Int,
    ) {
        Row(
            modifier = GlanceModifier
                .fillMaxWidth()
                .height(height)
                .background(ImageProvider(tile))
                .padding(start = ROW_START, end = ROW_END),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(modifier = GlanceModifier.width(nameWidth).padding(end = 4.dp)) {
                Text(
                    text = habit.name,
                    style = TextStyle(
                        color = themed(R.color.on_surface),
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Bold,
                    ),
                    maxLines = 1,
                )
                Streak(habit, days.last())
            }
            for (day in days) DayMark(habit, day, dayWidth, height)
        }
    }

    @Composable
    private fun Streak(habit: WidgetHabit, today: LocalDate) {
        val streak = habit.streakOn(today)
        if (streak == 0) return
        Row(verticalAlignment = Alignment.CenterVertically) {
            Image(
                provider = ImageProvider(R.drawable.ic_fire),
                contentDescription = null,
                modifier = GlanceModifier.size(13.dp),
                colorFilter = ColorFilter.tint(habit.colorProvider()),
            )
            Spacer(modifier = GlanceModifier.width(3.dp))
            Text(
                text = "$streak",
                style = TextStyle(
                    color = themed(R.color.on_surface_variant),
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold,
                ),
            )
        }
    }

    /** Like DayMarker in the app: a dot, or the habit's shape once it is done. */
    @Composable
    private fun DayMark(habit: WidgetHabit, day: LocalDate, width: Dp, height: Dp) {
        val isDone = day in habit.completedDates
        val date = day.format(DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.ENGLISH))
        Box(
            modifier = GlanceModifier
                .width(width)
                .height(height)
                .cornerRadius(16.dp)
                .semantics {
                    contentDescription = "${habit.name}, $date, ${if (isDone) "done" else "not done"}"
                }
                .clickable(
                    actionRunCallback<ToggleHabitAction>(
                        actionParametersOf(
                            HABIT_ID to habit.id,
                            DATE to day.format(DATE_FORMAT),
                        )
                    )
                ),
            contentAlignment = Alignment.Center,
        ) {
            Image(
                provider = ImageProvider(
                    if (isDone) habit.shape else R.drawable.habit_shape_circle
                ),
                contentDescription = null,
                modifier = GlanceModifier.size(if (isDone) minOf(height / 2, width - 6.dp) else 9.dp),
                colorFilter = ColorFilter.tint(
                    if (isDone) habit.colorProvider() else habit.dotColorProvider()
                ),
            )
        }
    }

    @Composable
    private fun Message(text: Int, onClick: Action) {
        Column(
            modifier = GlanceModifier.fillMaxSize().clickable(onClick),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Image(
                provider = ImageProvider(R.drawable.ic_launcher_foreground),
                contentDescription = null,
                modifier = GlanceModifier.size(64.dp),
            )
            Text(
                text = LocalContext.current.getString(text),
                style = TextStyle(
                    color = themed(R.color.on_surface),
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Medium,
                    textAlign = TextAlign.Center,
                ),
            )
        }
    }

    private fun tile(index: Int, count: Int) = when {
        count == 1 -> R.drawable.widget_tile_single
        index == 0 -> R.drawable.widget_tile_top
        index == count - 1 -> R.drawable.widget_tile_bottom
        else -> R.drawable.widget_tile_middle
    }

    private companion object {
        val PADDING = 10.dp
        val ROW_START = 14.dp
        val ROW_END = 6.dp
        val HEADER_HEIGHT = 32.dp
        val HEADER_GAP = 4.dp
        val ROW_GAP = 3.dp
        val MIN_ROW_HEIGHT = 48.dp
        val MIN_DAY_WIDTH = 28.dp
    }
}

private fun themed(color: Int) = ColorProvider(color)

private fun WidgetHabit.colorProvider() =
    ColorProvider(day = Color(colorOnLight), night = Color(color))

/** Tints can't be see-through, so this is mixed with the tile behind it. */
private fun WidgetHabit.dotColorProvider() = ColorProvider(
    day = Color(colorOnLight).copy(alpha = 0.35f).compositeOver(Color(0xFFEAEEF2)),
    night = Color(color).copy(alpha = 0.35f).compositeOver(Color(0xFF1B2023)),
)

private val HABIT_ID = ActionParameters.Key<String>("habitId")
private val DATE = ActionParameters.Key<String>("date")

/**
 * Action callback to handle habit completion toggles from the widget
 */
class ToggleHabitAction : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        val habitId = parameters[HABIT_ID] ?: return
        val date = parameters[DATE] ?: return

        // Shows the change at once, as the app may take seconds to start and save it.
        WidgetStore(context).toggle(habitId, date)
        HabitWidget().updateAll(context)

        // Handled by backgroundCallback in main.dart
        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("norm://toggleHabit?habitId=$habitId&date=$date")
        ).send()
    }
}
