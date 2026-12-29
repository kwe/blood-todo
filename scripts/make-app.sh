#!/bin/sh
# Builds the binary and wraps it into build/Todo.app, a double-clickable desktop window.
set -eu
cd "$(dirname "$0")/.."

if [ "$(uname -s)" != Darwin ]; then
    echo "make-app.sh: Todo.app is a macOS app; on other systems run bin/todo gui" >&2
    exit 1
fi
# Only the package's own field, four spaces in; a dep's version sits deeper or inside `Dep { }`.
version=$(sed -n 's/^    version: "\([^"]*\)"$/\1/p' package.blood)
[ "$(printf '%s\n' "$version" | wc -l)" -le 1 ] || { echo "make-app.sh: more than one version in package.blood" >&2; exit 1; }
[ -n "$version" ] || { echo "make-app.sh: no version in package.blood" >&2; exit 1; }

command -v blood >/dev/null || PATH="$HOME/.blood/bin:$PATH"
mkdir -p bin
blood build -o bin/todo

app=build/Todo.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp bin/todo "$app/Contents/Resources/todo"

cat > "$app/Contents/MacOS/Todo" <<'EOF'
#!/bin/sh
exec "$(dirname "$0")/../Resources/todo" gui
EOF
chmod +x "$app/Contents/MacOS/Todo"

cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Todo</string>
    <key>CFBundleIdentifier</key>
    <string>local.blood-todo</string>
    <key>CFBundleExecutable</key>
    <string>Todo</string>
    <key>CFBundleVersion</key>
    <string>$version</string>
    <key>CFBundleShortVersionString</key>
    <string>$version</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "Built $app"
