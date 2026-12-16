set -e
python3 - <<'__NEKO_PY__'
import pathlib, sys
p = pathlib.Path(".github/workflows/preview.yml")
s = p.read_text(encoding="utf-8")
if "ndk;25.0.8775105" in s:
    print("ALREADY PATCHED")
    sys.exit(0)
lines = [
    "      - name: Install NDK 25.0.8775105",
    "        run: |",
    '          SDKMANAGER="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"',
    '          [ -x "$SDKMANAGER" ] || SDKMANAGER="$ANDROID_HOME/tools/bin/sdkmanager"',
    '          yes | "$SDKMANAGER" "ndk;25.0.8775105"',
    "",
]
step = "\n".join(lines) + "\n"
for a in ["      - name: Native Build\n", "      - name: Gradle Build\n"]:
    if a not in s:
        sys.exit("missing anchor")
    s = s.replace(a, step + a, 1)
p.write_text(s, encoding="utf-8")
print("PATCHED preview.yml")
__NEKO_PY__
git add -A
git -c user.name="NekoBox Mod" -c user.email="neko@example.com" commit -m "ci: install NDK 25.0.8775105"
git push
echo "DONE"
