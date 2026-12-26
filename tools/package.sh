#!/bin/sh
# Stage just the files the native program opens at run time.
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d "$PWD/target/package.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
base="$stage/WizardWars"
mkdir -p "$base/target"
cp target/wizardwars target/ak47.mesh target/katana.mesh target/orkki.mesh target/font.atlas target/horizon.rgba target/slate.rgba target/oak.rgba target/flow.rgba target/sounds.pack "$base/target/"
cp PLAY.md "$base/"
cat >"$base/play" <<'PLAY'
#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec ./target/wizardwars "$@"
PLAY
chmod +x "$base/play"
archive=WizardWars-linux-x86_64.tar.gz
tar -C "$stage" -czf "$stage/$archive" WizardWars
mv "$stage/$archive" "target/$archive"
printf 'Created target/%s\n' "$archive"
