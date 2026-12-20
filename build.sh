#!/bin/sh
set -eu
cd "$(dirname "$0")"
sdk=$(cat flexscript.lock)
if [ ! -e flexscript ]; then
    git clone --no-checkout https://github.com/J45k4/flexscript.git flexscript
    git -C flexscript checkout --detach "$sdk"
fi
if [ "$(git -C flexscript rev-parse HEAD)" != "$sdk" ]; then
    echo "Expected Flexscript $sdk in flexscript/. Leaving your checkout untouched." >&2
    exit 1
fi

mkdir -p target
seed=${FLEXSCRIPT_COMPILER:-flexscript}
export FLEXSCRIPT_LIB="$PWD/flexscript/libs"
# Older seeds cannot read verifier annotations. Reuse the pinned SDK's
# bootstrap functions to build just the compiler, without its full CI suite.
if [ ! -x target/flex ] || [ "$(cat target/sdk 2>/dev/null || true)" != "$sdk" ] ||
   [ -n "$(find flexscript/compiler flexscript/vm -name '*.flex' -newer target/flex -print -quit)" ]; then
    sed -e 's|^import "lib/|import "../flexscript/scripts/lib/|' \
        -e '/^fn main(/,$d' flexscript/scripts/bootstrap.flex >target/bridge.flex
    cat >>target/bridge.flex <<'BRIDGE'
fn main(argc,argv) {
    h_environment(argc,argv);
    h_save(load64(argv+8),bs_strip(b_flatten(1)));
    return 0;
}
BRIDGE
    "$seed" target/bridge.flex -o target/bridge
    # Keep outputs in this project even when the SDK is a symlink.
    out="$PWD/target"
    (cd flexscript && "$out/bridge" "$out/core.flex")
    "$seed" target/core.flex -o target/core
    target/core flexscript/compiler/main.flex -o target/flex.new
    mv target/flex.new target/flex
    echo "$sdk" >target/sdk
fi

python3 -B tools/bake.py
case "${1:-build}" in
    web|serve|test-web)
        python3 -B tools/web.py
        case "$1" in
            serve) shift; exec bun target/web/server.mjs "$@" ;;
            test-web) exec tests/web.sh ;;
        esac
        exit 0 ;;
esac
python3 tools/shaders.py
target/flex --platform wizardwars.flex wizardwars.seta -o target/wizardwars.new
mv target/wizardwars.new target/wizardwars
case "${1:-build}" in
    build) ;;
    run) shift; exec target/wizardwars "$@" ;;
    test) exec tests/check.sh ;;
    test-webgpu) exec tests/webgpu.sh ;;
    package) exec tools/package.sh ;;
    *) echo "Usage: ./build.sh [build|run [OPTIONS]|test|test-webgpu|web|serve|test-web|package]" >&2; exit 2 ;;
esac
