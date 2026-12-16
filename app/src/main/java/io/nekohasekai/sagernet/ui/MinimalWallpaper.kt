package io.nekohasekai.sagernet.ui

import android.content.Context
import android.graphics.BitmapFactory
import android.net.Uri
import android.widget.ImageView
import androidx.appcompat.app.AppCompatActivity
import androidx.coordinatorlayout.widget.CoordinatorLayout
import java.io.File

object MinimalWallpaper {

    fun file(context: Context): File = File(context.filesDir, "wallpaper.jpg")

    fun save(context: Context, uri: Uri): Boolean = try {
        context.contentResolver.openInputStream(uri)?.use { input ->
            file(context).outputStream().use { output -> input.copyTo(output) }
        }
        file(context).exists()
    } catch (_: Exception) {
        false
    }

    fun attach(activity: AppCompatActivity, container: CoordinatorLayout) {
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
        image.alpha = 0.75f
        image.isClickable = false
        container.addView(image, 0, CoordinatorLayout.LayoutParams(-1, -1))
    }
}
