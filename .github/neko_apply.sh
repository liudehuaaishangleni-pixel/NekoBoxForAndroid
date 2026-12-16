set -e
cat > app/src/main/java/io/nekohasekai/sagernet/ui/MinimalWallpaper.kt <<'__NEKO_EOF__'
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
__NEKO_EOF__

python3 - <<'__NEKO_PY__'
import pathlib
import sys

def patch(rel, old_lines, new_lines):
    p = pathlib.Path(rel)
    s = p.read_text(encoding="utf-8")
    old = "".join(x + "\n" for x in old_lines)
    new = "".join(x + "\n" for x in new_lines)
    if s.count(old) == 1:
        p.write_text(s.replace(old, new, 1), encoding="utf-8")
        print("patched", rel)
    elif not new and old not in s:
        print("already", rel)
    else:
        sys.exit("FAILED " + rel)

patch("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt",
['        setContentView(binding.root)',
 '        if (MinimalWallpaper.isActive(this)) {',
 '            MinimalWallpaper.attach(this, binding.coordinator)',
 '            makeBarsTransparent()',
 '            applyEdgeToEdge()',
 '        }',
 '        binding.stats.setOnLongClickListener {'],
['        setContentView(binding.root)',
 '        MinimalWallpaper.attach(this, binding.coordinator)',
 '        binding.stats.setOnLongClickListener {'])

patch("app/src/main/res/xml/global_preferences.xml",
['        <SwitchPreference',
 '            app:defaultValue="true"',
 '            app:icon="@drawable/ic_image_photo"',
 '            app:key="wallpaperEnabled"',
 '            app:summary="主界面显示自定义壁纸"',
 '            app:title="启用壁纸" />',
 '        <androidx.preference.SeekBarPreference',
 '            app:defaultValue="75"',
 '            app:icon="@drawable/ic_baseline_color_lens_24"',
 '            app:key="wallpaperAlpha"',
 '            android:max="100"',
 '            app:min="0"',
 '            app:showSeekBarValue="true"',
 '            app:title="壁纸透明度（%）" />',
 '        <Preference',
 '            app:icon="@drawable/ic_image_photo"',
 '            app:key="wallpaperPick"',
 '            app:summary="从相册选择一张图片"',
 '            app:title="选择壁纸" />',
 '        <Preference',
 '            app:key="wallpaperClear"',
 '            app:title="移除壁纸" />'],
[])

print("ALL PATCHES OK")
__NEKO_PY__

git add -A
if git diff --cached --quiet; then
  echo "NO CHANGES"
else
  git -c user.name="NekoBox Mod" -c user.email="neko@example.com" commit -m "revert to v7 look, keep no-preview-dialog"
fi
git push
echo "DONE"
