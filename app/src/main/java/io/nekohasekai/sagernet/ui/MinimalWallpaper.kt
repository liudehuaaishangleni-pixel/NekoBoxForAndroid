package io.nekohasekai.sagernet.ui

import android.content.Context
import android.content.res.Configuration
import android.graphics.BitmapFactory
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.ImageView
import androidx.appcompat.app.AppCompatActivity
import androidx.coordinatorlayout.widget.CoordinatorLayout
import io.nekohasekai.sagernet.database.DataStore
import java.io.File

object MinimalWallpaper {

    const val KEY_ENABLED = "wallpaperEnabled"
    const val KEY_ALPHA = "wallpaperAlpha"

    fun file(context: Context): File = File(context.filesDir, "wallpaper.jpg")

    fun isEnabled(): Boolean = DataStore.configurationStore.getBoolean(KEY_ENABLED, true)

    fun getAlpha(): Int = DataStore.configurationStore.getInt(KEY_ALPHA, 75)

    fun hasImage(context: Context): Boolean = file(context).exists()

    fun isActive(context: Context): Boolean = isEnabled() && hasImage(context)

    fun save(context: Context, uri: Uri): Boolean = try {
        context.contentResolver.openInputStream(uri)?.use { input ->
            file(context).outputStream().use { output -> input.copyTo(output) }
        }
        file(context).exists()
    } catch (_: Exception) {
        false
    }

    fun attach(activity: AppCompatActivity, container: CoordinatorLayout) {
        if (!isEnabled()) return
        val f = file(activity)
        if (!f.exists()) return

        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(f.absolutePath, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return

        var sample = 1
        while (bounds.outWidth / sample > 1600) sample *= 2

        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val bitmap = BitmapFactory.decodeFile(f.absolutePath, options) ?: return

        val image = ImageView(activity)
        image.scaleType = ImageView.ScaleType.CENTER_CROP
        image.setImageBitmap(bitmap)
        image.alpha = getAlpha().coerceIn(0, 100) / 100f
        image.isClickable = false
        container.addView(image, 0, CoordinatorLayout.LayoutParams(-1, -1))

        val night = (activity.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val scrim = View(activity)
        scrim.setBackgroundColor(if (night) Color.BLACK else Color.WHITE)
        scrim.alpha = 0.55f
        scrim.isClickable = false
        container.addView(scrim, 1, CoordinatorLayout.LayoutParams(-1, -1))
    }
}
