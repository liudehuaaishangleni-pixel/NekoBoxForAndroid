set -e
mkdir -p app/src/main/res/values app/src/main/res/values-night app/src/main/java/io/nekohasekai/sagernet/ui

cat > app/src/main/res/values/colors_wallpaper.xml <<'__NEKO_EOF__'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="wallpaper_surface">#CCFFFFFF</color>
</resources>
__NEKO_EOF__

cat > app/src/main/res/values-night/colors_wallpaper.xml <<'__NEKO_EOF__'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="wallpaper_surface">#CC1C1B1F</color>
</resources>
__NEKO_EOF__

cat > app/src/main/res/values/themes_wallpaper.xml <<'__NEKO_EOF__'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="ThemeOverlay.SagerNet.Wallpaper" parent="">
        <item name="colorSurface">@color/wallpaper_surface</item>
    </style>
</resources>
__NEKO_EOF__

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

p = pathlib.Path("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt")
s = p.read_text(encoding="utf-8")

def rep(old, new):
    global s
    if s.count(old) != 1:
        sys.exit("FAILED")
    s = s.replace(old, new, 1)

rep('''import androidx.activity.addCallback
''', '''import androidx.activity.addCallback
import androidx.activity.result.contract.ActivityResultContracts
''')

rep('''    lateinit var binding: LayoutMainBinding
    lateinit var navigation: NavigationView
''', '''    lateinit var binding: LayoutMainBinding
    lateinit var navigation: NavigationView
    private val pickWallpaper =
        registerForActivityResult(ActivityResultContracts.GetContent()) { uri ->
            if (uri != null && MinimalWallpaper.save(this, uri)) recreate()
        }
''')

rep('''    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        binding = LayoutMainBinding.inflate(layoutInflater)''', '''    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        theme.applyStyle(R.style.ThemeOverlay_SagerNet_Wallpaper, true)

        binding = LayoutMainBinding.inflate(layoutInflater)''')

rep('''        setContentView(binding.root)
        changeState(BaseService.State.Idle)''', '''        setContentView(binding.root)
        MinimalWallpaper.attach(this, binding.coordinator)
        binding.stats.setOnLongClickListener {
            pickWallpaper.launch("image/*")
            true
        }
        changeState(BaseService.State.Idle)''')

p.write_text(s, encoding="utf-8")
print("PATCHED MainActivity.kt")
__NEKO_PY__

git add -A
git -c user.name="NekoBox Mod" -c user.email="neko@example.com" commit -m "feat: minimal custom wallpaper"
git push
echo "DONE"
