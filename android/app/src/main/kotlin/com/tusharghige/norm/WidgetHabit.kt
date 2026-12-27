package com.tusharghige.norm

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import androidx.core.content.edit
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

/** Same format as DateTime.onlydate in the Flutter code. */
val DATE_FORMAT: DateTimeFormatter = DateTimeFormatter.ofPattern("dd-MM-yyyy", Locale.US)

class WidgetHabit(
    val id: String,
    val name: String,
    /** For the dark theme. */
    val color: Int,
    val colorOnLight: Int,
    /** Drawable of a completed day. */
    val shape: Int,
    val completedDates: Set<LocalDate>,
    private val streak: Int,
    private val streakEnd: LocalDate?,
) {
    /** The app may not have run since the streak ended. */
    fun streakOn(date: LocalDate) = if (streakEnd != null && date < streakEnd) streak else 0
}

/** What WidgetService.dart saves, and the habits picked for each widget. */
class WidgetStore(private val preferences: SharedPreferences) {
    constructor(context: Context) : this(HomeWidgetPlugin.getData(context))

    /** All habits, or null if the app has not saved any data yet. */
    fun habits(): List<WidgetHabit>? {
        val json = preferences.getString("habits_data", null) ?: return null
        return try {
            val data = JSONObject(json)
            val habits = data.getJSONArray("habits")
            List(habits.length()) { habit(habits.getJSONObject(it), data) }
        } catch (e: Exception) {
            Log.e("HabitWidget", "Error loading widget data", e)
            null
        }
    }

    /**
     * Ticks a day on or off until the app, which has the actual data, saves the
     * outcome and with it the new streak.
     */
    fun toggle(habitId: String, date: String) {
        val data = JSONObject(preferences.getString("habits_data", null) ?: return)
        val habits = data.getJSONArray("habits")
        val habit = (0 until habits.length()).map(habits::getJSONObject)
            .find { it.getString("id") == habitId } ?: return
        val saved = habit.optJSONArray("completedDates") ?: return
        val dates = List(saved.length(), saved::getString)
        habit.put("completedDates", JSONArray(if (date in dates) dates - date else dates + date))
        preferences.edit(commit = true) { putString("habits_data", data.toString()) }
    }

    /**
     * Ids of the habits to show on a widget. Null for a widget from before they
     * could be picked, which goes on showing all of them.
     */
    fun picked(appWidgetId: Int): Set<String>? =
        preferences.getStringSet(pickedKey(appWidgetId), null)?.toSet()

    /** Written at once, as the widget is redrawn right after. */
    fun pick(appWidgetId: Int, habitIds: Set<String>) =
        preferences.edit(commit = true) { putStringSet(pickedKey(appWidgetId), habitIds) }

    fun forget(appWidgetIds: IntArray) =
        preferences.edit { appWidgetIds.forEach { remove(pickedKey(it)) } }

    /** Widgets get new ids when a backup is restored. */
    fun renumber(oldIds: IntArray, newIds: IntArray) {
        val picked = oldIds.map(::picked)
        preferences.edit {
            oldIds.forEach { remove(pickedKey(it)) }
            newIds.zip(picked).forEach { (id, habits) ->
                if (habits != null) putStringSet(pickedKey(id), habits)
            }
        }
    }

    private fun pickedKey(appWidgetId: Int) = "picked_habits_$appWidgetId"

    private fun habit(habit: JSONObject, data: JSONObject): WidgetHabit {
        val color = habit.getInt("color")
        return WidgetHabit(
            id = habit.getString("id"),
            name = habit.getString("name"),
            color = color,
            // Up to 0.4.0 the app didn't save the fields below. Its data stays in
            // place after an update until the app is opened.
            colorOnLight = habit.optInt("colorOnLight", color),
            shape = shape(habit.optString("shape")),
            streak = habit.optInt("streak"),
            streakEnd = habit.optString("streakEnd").takeIf { it.isNotEmpty() }
                ?.let { LocalDate.parse(it, DATE_FORMAT) },
            completedDates = completedDates(habit, data),
        )
    }

    private fun completedDates(habit: JSONObject, data: JSONObject): Set<LocalDate> {
        habit.optJSONArray("completedDates")?.let { dates ->
            return List(dates.length()) { LocalDate.parse(dates.getString(it), DATE_FORMAT) }.toSet()
        }
        // Up to 0.3.1 the app saved 7 flags ending on the day it wrote them.
        val savedOn = Instant.ofEpochMilli(data.getLong("timestamp"))
            .atZone(ZoneId.systemDefault()).toLocalDate()
        val completions = habit.getJSONArray("completions")
        return (0 until completions.length())
            .filter { completions.getBoolean(it) }
            .map { savedOn.minusDays(6L - it) }
            .toSet()
    }

    /** Drawable for the name of a HabitShape in the Flutter code. */
    private fun shape(name: String) = when (name) {
        "clover" -> R.drawable.habit_shape_clover
        "flower" -> R.drawable.habit_shape_flower
        "sunny" -> R.drawable.habit_shape_sunny
        "diamond" -> R.drawable.habit_shape_diamond
        "gem" -> R.drawable.habit_shape_gem
        "heart" -> R.drawable.habit_shape_heart
        "circle" -> R.drawable.habit_shape_circle
        else -> R.drawable.habit_shape_cookie
    }
}
