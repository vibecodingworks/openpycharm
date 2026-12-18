#!/bin/sh
# Install only the branded command. The app bundle and shell configuration stay intact.
set -eu
if [ "$(/usr/bin/uname -s)" != Darwin ]; then
    echo "This installer is for macOS." >&2
    exit 1
fi
dest="$HOME/.local/bin"
target="$dest/openpycharm"
mkdir -p "$dest"
tmp=$(mktemp "$dest/.openpycharm.XXXXXXXX")
trap 'rm -f "$tmp"' EXIT
cat >"$tmp" <<'LAUNCHER'
#!/bin/sh
# OpenPyCharm command-line launcher
set -eu
app=${OPENPYCHARM_APP:-"$HOME/Applications/OpenPyCharm.app"}
if [ -z "${OPENPYCHARM_APP:-}" ] && [ ! -x "$app/Contents/bin/openpycharm" ]; then
    app="/Applications/OpenPyCharm.app"
fi
launcher="$app/Contents/bin/openpycharm"
if [ ! -x "$launcher" ]; then
    echo "openpycharm: install OpenPyCharm.app in /Applications or ~/Applications, or set OPENPYCHARM_APP to its path." >&2
    exit 127
fi

# Launch Services resolves existing paths from the caller's working directory and
# reuses a running IDE. Let the bundled launcher interpret switches and subcommands.
if [ "${1:-}" = -w ]; then
    shift
    set -- --wait "$@"
fi
for arg in "$@"; do
    case "$arg" in
        -*|diff|merge|format|inspect) exec "$launcher" "$@" ;;
    esac
    if [ ! -e "$arg" ]; then
        exec "$launcher" "$@"
    fi
done
exec /usr/bin/open -a "$app" -- "$@"
LAUNCHER
chmod 755 "$tmp"
# Link the fully written file atomically without replacing a user command.
if [ -L "$target" ] || { [ -e "$target" ] && { [ ! -f "$target" ] || ! cmp -s "$tmp" "$target"; }; }; then
    echo "A different file already exists at $target. Move it aside before installing." >&2
    exit 1
fi
if [ ! -e "$target" ]; then
    ln "$tmp" "$target"
elif [ ! -x "$target" ]; then
    chmod u+x "$target"
fi
echo "Installed $target"
case ":${PATH:-}:" in
    *":$dest:"*) echo 'Try openpycharm . from a project directory.' ;;
    *) echo 'Add this line to ~/.zshrc (or your shell profile), then open a new terminal:'
       echo 'export PATH="$HOME/.local/bin:$PATH"' ;;
esac
