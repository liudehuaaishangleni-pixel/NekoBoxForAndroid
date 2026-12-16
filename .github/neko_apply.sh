set -e
python3 - <<'__NEKO_PY__'
import pathlib
p = pathlib.Path("app/src/main/res/xml/global_preferences.xml")
s = p.read_text(encoding="utf-8")
if 'app:max="100"' in s:
    s = s.replace('app:max="100"', 'android:max="100"', 1)
    p.write_text(s, encoding="utf-8")
    print("fixed SeekBarPreference max attribute")
else:
    print("already fixed")
__NEKO_PY__
git add -A
if git diff --cached --quiet; then
  echo "NO CHANGES"
else
  git -c user.name="NekoBox Mod" -c user.email="neko@example.com" commit -m "fix: SeekBarPreference max attr"
fi
git push
echo "DONE"
