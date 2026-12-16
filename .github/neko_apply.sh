set -e
python3 - <<'__NEKO_PY__'
import pathlib
p = pathlib.Path("app/src/main/java/io/nekohasekai/sagernet/ui/MainActivity.kt")
s = p.read_text(encoding="utf-8")
line = "        view.findViewById<View>(R.id.group_tab)?.setBackgroundColor(Color.TRANSPARENT)\n"
if line in s:
    s = s.replace(line, "", 1)
    p.write_text(s, encoding="utf-8")
    print("removed group_tab line")
else:
    print("already removed")
__NEKO_PY__
git add -A
if git diff --cached --quiet; then
  echo "NO CHANGES"
else
  git -c user.name="NekoBox Mod" -c user.email="neko@example.com" commit -m "fix: remove missing group_tab id"
fi
git push
echo "DONE"
