package com.tusharghige.norm

import es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver

class HabitWidgetProvider : HomeWidgetGlanceWidgetReceiver<HabitWidget>() {
    override val glanceAppWidget = HabitWidget()
}
