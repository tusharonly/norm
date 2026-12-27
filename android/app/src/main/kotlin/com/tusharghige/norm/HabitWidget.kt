package com.tusharghige.norm

import android.content.Context
import android.util.Log
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.state.GlanceStateDefinition
import androidx.glance.currentState
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import androidx.glance.layout.*
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.items
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.text.FontWeight
import androidx.glance.appwidget.cornerRadius
import androidx.glance.action.clickable
import androidx.glance.action.actionStartActivity
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionParametersOf
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.unit.ColorProvider
import android.net.Uri
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.time.format.TextStyle as DayNameStyle

class HabitWidget : GlanceAppWidget() {

    // CRITICAL: Required for home_widget to update the widget
    // See: https://docs.page/abausg/home_widget/setup/android
    override val stateDefinition: GlanceStateDefinition<*>
        get() = HomeWidgetGlanceStateDefinition()

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        provideContent {
            WidgetContent(currentState())
        }
    }

    @Composable
    private fun WidgetContent(currentState: HomeWidgetGlanceState) {
        val habits = loadHabits(currentState)
        val today = LocalDate.now()
        val days = (6L downTo 0L).map { today.minusDays(it) }

        Column(
            modifier = GlanceModifier
                .fillMaxWidth()
                .background(ColorProvider(androidx.compose.ui.graphics.Color.Black))
                .cornerRadius(16.dp)
                .padding(16.dp)
                .clickable(actionStartActivity<MainActivity>())
        ) {
            if (habits == null) {
                EmptyState("No data yet\nOpen app to sync")
            } else if (habits.isEmpty()) {
                EmptyState("No habits yet\nTap to open app")
            } else {
                // Day labels row
                Row(
                    modifier = GlanceModifier
                        .fillMaxWidth()
                        .padding(bottom = 8.dp)
                ) {
                    // Empty space for habit names (fixed width to match habit names below)
                    Spacer(modifier = GlanceModifier.width(90.dp))

                    // Small spacer to match habit row
                    Spacer(modifier = GlanceModifier.width(8.dp))

                    // Day labels (takes remaining space)
                    Row(
                        modifier = GlanceModifier.defaultWeight(),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        for (day in days) {
                            Box(
                                modifier = GlanceModifier.defaultWeight(),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = day.dayOfWeek.getDisplayName(DayNameStyle.NARROW, Locale.ENGLISH),
                                    style = TextStyle(
                                        color = ColorProvider(
                                            if (day == today) 
                                                androidx.compose.ui.graphics.Color(0xFFa7e3fb) 
                                            else 
                                                androidx.compose.ui.graphics.Color(0x66808080)
                                        ),
                                        fontSize = 14.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                )
                            }
                        }
                    }
                }

                // Habits list (scrollable - no limit, all habits shown)
                LazyColumn(
                    modifier = GlanceModifier.fillMaxWidth().defaultWeight()
                ) {
                    items(habits) { habit ->
                        HabitRow(habit, days)
                    }
                }
            }
        }
    }

    @Composable
    private fun HabitRow(habit: WidgetHabit, days: List<LocalDate>) {
        Row(
            modifier = GlanceModifier
                .fillMaxWidth()
                .padding(vertical = 2.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            // Habit name (fixed width ~30% of typical widget)
            Box(
                modifier = GlanceModifier.width(90.dp),
                contentAlignment = Alignment.CenterStart
            ) {
                Text(
                    text = habit.name,
                    style = TextStyle(
                        color = ColorProvider(androidx.compose.ui.graphics.Color.White),
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Medium
                    ),
                    maxLines = 1
                )
            }
            
            // Small spacer
            Spacer(modifier = GlanceModifier.width(8.dp))
            
            // Completion indicators (takes remaining space, ~70%)
            Row(
                modifier = GlanceModifier.defaultWeight(),
                horizontalAlignment = Alignment.End,
                verticalAlignment = Alignment.CenterVertically
            ) {
                for (day in days) {
                    Box(
                        modifier = GlanceModifier
                            .defaultWeight()
                            .padding(vertical = 4.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        // Fixed size container for consistent click area with rounded ripple
                        Box(
                            modifier = GlanceModifier
                                .fillMaxWidth()
                                .height(24.dp)
                                .cornerRadius(12.dp) // Rounded click ripple
                                .clickable(
                                    onClick = actionRunCallback<ToggleHabitAction>(
                                        parameters = actionParametersOf(
                                            HABIT_ID to habit.id,
                                            DATE to day.format(DATE_FORMAT)
                                        )
                                    )
                                ),
                            contentAlignment = Alignment.Center
                        ) {
                            CompletionIndicator(
                                isCompleted = day in habit.completedDates,
                                color = androidx.compose.ui.graphics.Color(habit.color)
                            )
                        }
                    }
                }
            }
        }
    }

    @Composable
    private fun CompletionIndicator(isCompleted: Boolean, color: androidx.compose.ui.graphics.Color) {
        val size = if (isCompleted) 18.dp else 8.dp
        val radius = if (isCompleted) 4.dp else 10.dp
        val alpha = if (isCompleted) 1f else 0.4f
        
        Box(
            modifier = GlanceModifier
                .size(size)
                .background(ColorProvider(color.copy(alpha = alpha)))
                .cornerRadius(radius),
            content = {}
        )
    }

    @Composable
    private fun EmptyState(message: String) {
        Box(
            modifier = GlanceModifier
                .fillMaxSize()
                .padding(top = 24.dp),
            contentAlignment = Alignment.TopCenter
        ) {
            Text(
                text = message,
                style = TextStyle(
                    color = ColorProvider(androidx.compose.ui.graphics.Color(0xFF808080)),
                    fontSize = 13.sp
                )
            )
        }
    }

    /** Reads what WidgetService.dart saved, or null if there is nothing yet. */
    private fun loadHabits(currentState: HomeWidgetGlanceState): List<WidgetHabit>? {
        val json = currentState.preferences.getString("habits_data", null) ?: return null
        return try {
            val data = JSONObject(json)
            val habits = data.getJSONArray("habits")
            List(habits.length()) { index ->
                val habit = habits.getJSONObject(index)
                WidgetHabit(
                    id = habit.getString("id"),
                    name = habit.getString("name"),
                    color = habit.getInt("color"),
                    completedDates = completedDates(habit, data),
                )
            }
        } catch (e: Exception) {
            Log.e("HabitWidget", "Error loading widget data", e)
            null
        }
    }

    private fun completedDates(habit: JSONObject, data: JSONObject): Set<LocalDate> {
        habit.optJSONArray("completedDates")?.let { dates ->
            return List(dates.length()) { LocalDate.parse(dates.getString(it), DATE_FORMAT) }.toSet()
        }
        // Up to 0.3.1 the app saved 7 flags ending on the day it wrote them. They
        // stay in place after an update until the app is opened.
        val savedOn = Instant.ofEpochMilli(data.getLong("timestamp"))
            .atZone(ZoneId.systemDefault()).toLocalDate()
        val completions = habit.getJSONArray("completions")
        return (0 until completions.length())
            .filter { completions.getBoolean(it) }
            .map { savedOn.minusDays(6L - it) }
            .toSet()
    }
}

private class WidgetHabit(
    val id: String,
    val name: String,
    val color: Int,
    val completedDates: Set<LocalDate>,
)

/** Same format as DateTime.onlydate in the Flutter code. */
private val DATE_FORMAT = DateTimeFormatter.ofPattern("dd-MM-yyyy", Locale.US)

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

        // Handled by backgroundCallback in main.dart
        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("norm://toggleHabit?habitId=$habitId&date=$date")
        ).send()
    }
}
