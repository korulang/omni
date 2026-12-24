#!/bin/zsh
# Run the native Commander test alongside the standalone green/purple Opal study.
set -eu
cd "${0:A:h}/../../oshun"
mkdir -p /tmp/omni_world /tmp/archivo/Archivo_Black
font=/tmp/archivo/Archivo_Black/ArchivoBlack-Regular.ttf
if [[ ! -f "$font" ]]; then
    cp ../koru/scratch/koru-fly/assets/fonts/ArchivoBlack-Regular.ttf "$font"
fi
bin=canvas/tests/omni-milk
for source in canvas/tests/{commander.k,opal.kz,Opal.metal} canvas/index.macos.kz; do
    if [[ ! -x "$bin" || "$source" -nt "$bin" ]]; then
        KORU_COMPILE_MEM_MB=8192 ../koru/zig-out/bin/koruc build canvas/tests/commander.k -o omni-milk
        break
    fi
done
exec "$bin" "$@"
