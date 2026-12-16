set -e
cat > app/src/main/java/io/nekohasekai/sagernet/ui/MinimalWallpaper.kt <<'__NEKO_EOF__'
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
    elif new and s.count(new) >= 1:
        print("already", rel)
    elif not new and old not in s:
        print("already", rel)
    else:
        sys.exit("FAILED " + rel)

# 1. global_preferences.xml
old = [
'        <moe.matsuri.nb4a.ui.SimpleMenuPreference',
'            app:defaultValue="0"',
'            app:entries="@array/night_mode"',
'            app:entryValues="@array/int_array_4"',
'            app:icon="@drawable/ic_baseline_wb_sunny_24"',
'            app:key="nightTheme"',
'            app:title="@string/night_mode"',
'            app:useSimpleSummaryProvider="true" />',
]
new = old + [
'        <SwitchPreference',
'            app:defaultValue="true"',
'            app:icon="@drawable/ic_image_photo"',
'            app:key="wallpaperEnabled"',
'            app:summary="主界面显示自定义壁纸"',
'            app:title="启用壁纸" />',
'        <androidx.preference.SeekBarPreference',
'            app:defaultValue="75"',
'            app:icon="@drawable/ic_baseline_color_lens_24"',
'            app:key="wallpaperAlpha"',
'            app:max="100"',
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
'            app:title="移除壁纸" />',
]
patch("app/src/main/res/xml/global_preferences.xml", old, new)

# 2. SettingsPreferenceFragment imports
patch("app/src/main/java/io/nekohasekai/sagernet/ui/SettingsPreferenceFragment.kt",
['import android.widget.EditText'],
['import android.widget.EditText',
 'import android.widget.Toast',
 'import androidx.activity.result.contract.ActivityResultContracts'])

# 3. SettingsPreferenceFragment picker property
patch("app/src/main/java/io/nekohasekai/sagernet/ui/SettingsPreferenceFragment.kt",
['class SettingsPreferenceFragment : PreferenceFragmentCompat() {',
 '',
 '    private lateinit var isProxyApps: SwitchPreference'],
['class SettingsPreferenceFragment : PreferenceFragmentCompat() {',
 '',
 '    private val wallpaperPicker =',
 '        registerForActivityResult(ActivityResultContracts.GetContent()) { uri ->',
 '            if (uri != null && MinimalWallpaper.save(requireContext(), uri)) {',
 '                Toast.makeText(requireContext(), "壁纸已设置", Toast.LENGTH_SHORT).show()',
 '                requireActivity().recreate()',
 '            }',
 '        }',
 '',
 '    private lateinit var isProxyApps: SwitchPreference'])

# 4. SettingsPreferenceFragment click listeners
patch("app/src/main/java/io/nekohasekai/sagernet/ui/SettingsPreferenceFragment.kt",
['        addPreferencesFromResource(R.xml.global_preferences)',
 '',
 '        val appTheme = findPreference<ColorPickerPreference>(Key.APP_THEME)!!'],
['        addPreferencesFromResource(R.xml.global_preferences)',
 '',
 '        findPreference<Preference>("wallpaperPick")?.setOnPreferenceClickListener {',
 '            wallpaperPicker.launch("image/*")',
 '            true',
 '        }',
 '        findPreference<Preference>("wallpaperClear")?.setOnPreferenceClickListener {',
 '            MinimalWallpaper.file(requireContext()).delete()',
 '            Toast.makeText(requireContext(), "壁纸已移除", Toast.LENGTH_SHORT).show()',
 '            requireActivity().recreate()',
 '            true',
 '        }',
 '',
 '        val appTheme = findPreference<ColorPickerPreference>(Key.APP_THEME)!!'])

# 5. MainActivity imports
patch("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt",
['import android.content.Intent'],
['import android.content.Intent',
 'import android.content.res.ColorStateList',
 'import android.graphics.Color',
 'import android.view.View',
 'import androidx.core.view.ViewCompat',
 'import androidx.core.view.WindowInsetsCompat',
 'import androidx.fragment.app.Fragment',
 'import androidx.fragment.app.FragmentManager'])

# 6. MainActivity attach block
patch("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt",
['        setContentView(binding.root)',
 '        MinimalWallpaper.attach(this, binding.coordinator)',
 '        binding.stats.setOnLongClickListener {'],
['        setContentView(binding.root)',
 '        if (MinimalWallpaper.isActive(this)) {',
 '            MinimalWallpaper.attach(this, binding.coordinator)',
 '            makeBarsTransparent()',
 '            applyEdgeToEdge()',
 '        }',
 '        binding.stats.setOnLongClickListener {'])

# 7. MainActivity helper functions
patch("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt",
['    override fun onDestroy() {'],
['    private fun makeBarsTransparent() {',
 '        binding.stats.backgroundTintList = ColorStateList.valueOf(Color.TRANSPARENT)',
 '        val callback = object : FragmentManager.FragmentLifecycleCallbacks() {',
 '            override fun onFragmentViewCreated(',
 '                fm: FragmentManager,',
 '                fragment: Fragment,',
 '                view: View,',
 '                savedInstanceState: Bundle?',
 '            ) {',
 '                tintWallpaperBars(view)',
 '                ViewCompat.requestApplyInsets(this@MainActivity.findViewById(android.R.id.content))',
 '            }',
 '        }',
 '        supportFragmentManager.registerFragmentLifecycleCallbacks(callback, false)',
 '        supportFragmentManager.fragments.forEach { fragment ->',
 '            fragment.view?.let { tintWallpaperBars(it) }',
 '        }',
 '    }',
 '',
 '    private fun tintWallpaperBars(view: View) {',
 '        view.findViewById<View>(R.id.appbar)?.setBackgroundColor(Color.TRANSPARENT)',
 '        view.findViewById<View>(R.id.toolbar)?.setBackgroundColor(Color.TRANSPARENT)',
 '        view.findViewById<View>(R.id.group_tab)?.setBackgroundColor(Color.TRANSPARENT)',
 '        view.findViewById<View>(R.id.tools_tab)?.setBackgroundColor(Color.TRANSPARENT)',
 '    }',
 '',
 '    private fun applyEdgeToEdge() {',
 '        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {',
 '            window.setDecorFitsSystemWindows(false)',
 '            window.statusBarColor = Color.TRANSPARENT',
 '            window.navigationBarColor = Color.TRANSPARENT',
 '        } else {',
 '            window.decorView.systemUiVisibility = window.decorView.systemUiVisibility or',
 '                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or View.SYSTEM_UI_FLAG_LAYOUT_STABLE',
 '            window.statusBarColor = Color.TRANSPARENT',
 '        }',
 '        ViewCompat.setOnApplyWindowInsetsListener(findViewById(android.R.id.content)) { _, insets ->',
 '            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars())',
 '            supportFragmentManager.fragments.forEach { fragment ->',
 '                fragment.view?.findViewById<View>(R.id.appbar)?.let { appbar ->',
 '                    appbar.setPadding(',
 '                        appbar.paddingLeft,',
 '                        bars.top,',
 '                        appbar.paddingRight,',
 '                        appbar.paddingBottom',
 '                    )',
 '                }',
 '            }',
 '            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {',
 '                binding.stats.setPadding(',
 '                    binding.stats.paddingLeft,',
 '                    binding.stats.paddingTop,',
 '                    binding.stats.paddingRight,',
 '                    bars.bottom',
 '                )',
 '            }',
 '            insets',
 '        }',
 '        ViewCompat.requestApplyInsets(findViewById(android.R.id.content))',
 '    }',
 '',
 '    override fun onDestroy() {'])

# 8. MainActivity settings change rebuild
patch("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt",
['        when (key) {',
 '            Key.SERVICE_MODE -> onBinderDied()'],
['        when (key) {',
 '            "wallpaperEnabled", "wallpaperAlpha" -> recreate()',
 '            Key.SERVICE_MODE -> onBinderDied()'])

# 9. MainActivity remove preview dialog
patch("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt",
['        if (isPreview) {',
 '            MaterialAlertDialogBuilder(this)',
 '                .setTitle(BuildConfig.PRE_VERSION_NAME)',
 '                .setMessage(R.string.preview_version_hint)',
 '                .setPositiveButton(android.R.string.ok, null)',
 '                .show()',
 '        }'],
[])

print("ALL PATCHES OK")
__NEKO_PY__

git add -A
if git diff --cached --quiet; then
  echo "NO CHANGES"
else
  git -c user.name="NekoBox Mod" -c user.email="neko@example.com" commit -m "feat: wallpaper switch, opacity, fullscreen edge-to-edge, scrim"
fi
git push
echo "DONE"
