package com.tusharghige.norm

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.colorResource
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.lifecycle.lifecycleScope
import kotlinx.coroutines.launch

/** Picks the habits of a widget, when it is added and when editing it later. */
class HabitWidgetConfigureActivity : ComponentActivity() {
    private val appWidgetId by lazy {
        intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Leaving without picking anything doesn't add the widget.
        setResult(RESULT_CANCELED, result())
        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }
        enableEdgeToEdge()

        val store = WidgetStore(this)
        val habits = store.habits().orEmpty()
        val ids = habits.map { it.id }.toSet()
        // A widget from before habits could be picked shows all of them.
        val isExisting = intent.getBooleanExtra(IS_EXISTING, false)
        val picked = store.picked(appWidgetId)?.intersect(ids)
            ?: if (isExisting) ids else emptySet()

        setContent {
            HabitPicker(
                habits = habits,
                initiallyPicked = picked,
                onClose = ::finish,
                onOpenApp = {
                    startActivity(Intent(this, MainActivity::class.java))
                    finish()
                },
                onDone = ::save,
            )
        }
    }

    private fun save(habitIds: Set<String>) {
        WidgetStore(this).pick(appWidgetId, habitIds)
        setResult(RESULT_OK, result())
        lifecycleScope.launch {
            val id = GlanceAppWidgetManager(this@HabitWidgetConfigureActivity)
                .getGlanceIdBy(appWidgetId)
            HabitWidget().update(this@HabitWidgetConfigureActivity, id)
            finish()
        }
    }

    private fun result() = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)

    companion object {
        private const val IS_EXISTING = "isExisting"

        /** For a widget that is already on the home screen. */
        fun intent(context: Context, appWidgetId: Int): Intent =
            Intent(context, HabitWidgetConfigureActivity::class.java)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                .putExtra(IS_EXISTING, true)
                // Extras alone don't keep the intents of several widgets apart.
                .setData(Uri.parse("norm://widget/$appWidgetId"))
    }
}

@Composable
private fun HabitPicker(
    habits: List<WidgetHabit>,
    initiallyPicked: Set<String>,
    onClose: () -> Unit,
    onOpenApp: () -> Unit,
    onDone: (Set<String>) -> Unit,
) {
    var picked by rememberSaveable { mutableStateOf(ArrayList(initiallyPicked)) }
    val fonts = figtree()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(colorResource(R.color.surface))
            .safeDrawingPadding(),
    ) {
        IconButton(onClick = onClose, modifier = Modifier.padding(4.dp)) {
            Icon(
                painter = painterResource(R.drawable.ic_close),
                contentDescription = stringResource(R.string.configure_close),
                tint = colorResource(R.color.on_surface),
            )
        }
        Text(
            text = stringResource(R.string.configure_title),
            style = TextStyle(fontFamily = fonts, fontWeight = FontWeight.ExtraBold, fontSize = 32.sp),
            color = colorResource(R.color.on_surface),
            modifier = Modifier.padding(horizontal = 24.dp),
        )
        Text(
            text = stringResource(
                if (habits.isEmpty()) R.string.configure_no_habits else R.string.configure_subtitle
            ),
            style = TextStyle(fontFamily = fonts, fontSize = 16.sp),
            color = colorResource(R.color.on_surface_variant),
            modifier = Modifier.padding(start = 24.dp, end = 24.dp, top = 4.dp, bottom = 12.dp),
        )
        LazyColumn(
            modifier = Modifier.weight(1f),
            contentPadding = PaddingValues(12.dp),
            verticalArrangement = Arrangement.spacedBy(3.dp),
        ) {
            itemsIndexed(habits, key = { _, habit -> habit.id }) { index, habit ->
                val top = if (index == 0) 28.dp else 6.dp
                val bottom = if (index == habits.lastIndex) 28.dp else 6.dp
                HabitOption(
                    habit = habit,
                    isPicked = habit.id in picked,
                    fonts = fonts,
                    modifier = Modifier.clip(RoundedCornerShape(top, top, bottom, bottom)),
                    onToggle = { isPicked ->
                        picked = ArrayList(if (isPicked) picked + habit.id else picked - habit.id)
                    },
                )
            }
        }
        Button(
            onClick = { if (habits.isEmpty()) onOpenApp() else onDone(picked.toSet()) },
            enabled = habits.isEmpty() || picked.isNotEmpty(),
            colors = ButtonDefaults.buttonColors(
                containerColor = colorResource(R.color.primary),
                contentColor = colorResource(R.color.on_primary),
                disabledContainerColor = colorResource(R.color.surface_container),
                disabledContentColor = colorResource(R.color.on_surface_variant).copy(alpha = 0.6f),
            ),
            modifier = Modifier.fillMaxWidth().padding(12.dp).heightIn(min = 56.dp),
        ) {
            Text(
                text = stringResource(
                    if (habits.isEmpty()) R.string.configure_open_app else R.string.configure_done
                ),
                style = TextStyle(fontFamily = fonts, fontWeight = FontWeight.SemiBold, fontSize = 16.sp),
            )
        }
    }
}

@Composable
private fun HabitOption(
    habit: WidgetHabit,
    isPicked: Boolean,
    fonts: FontFamily,
    onToggle: (Boolean) -> Unit,
    modifier: Modifier,
) {
    val color = Color(if (isSystemInDarkTheme()) habit.color else habit.colorOnLight)
    val size by animateDpAsState(
        targetValue = if (isPicked) 40.dp else 14.dp,
        animationSpec = spring(Spring.DampingRatioMediumBouncy, Spring.StiffnessMediumLow),
        label = "mark",
    )

    Row(
        modifier = modifier
            .fillMaxWidth()
            .background(colorResource(R.color.surface_container))
            .toggleable(value = isPicked, role = Role.Checkbox, onValueChange = onToggle)
            .heightIn(min = 72.dp)
            .padding(start = 20.dp, end = 16.dp, top = 8.dp, bottom = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = habit.name,
            style = TextStyle(fontFamily = fonts, fontWeight = FontWeight.Bold, fontSize = 18.sp),
            color = colorResource(R.color.on_surface),
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f).padding(end = 12.dp),
        )
        Box(modifier = Modifier.size(48.dp), contentAlignment = Alignment.Center) {
            Icon(
                painter = painterResource(
                    if (isPicked) habit.shape else R.drawable.habit_shape_circle
                ),
                contentDescription = null,
                tint = if (isPicked) color else color.copy(alpha = 0.4f),
                modifier = Modifier.requiredSize(size),
            )
            if (isPicked) {
                Icon(
                    painter = painterResource(R.drawable.ic_check),
                    contentDescription = null,
                    tint = Color.Black,
                    modifier = Modifier.size(20.dp),
                )
            }
        }
    }
}

/** The app's font, which is among its Flutter assets. */
@Composable
private fun figtree(): FontFamily {
    val assets = LocalContext.current.assets
    return remember(assets) {
        fun font(name: String, weight: FontWeight) =
            Font("flutter_assets/fonts/Figtree-$name.ttf", assets, weight)
        FontFamily(
            font("Regular", FontWeight.Normal),
            font("SemiBold", FontWeight.SemiBold),
            font("Bold", FontWeight.Bold),
            font("ExtraBold", FontWeight.ExtraBold),
        )
    }
}
