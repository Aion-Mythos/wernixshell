#!/bin/sh
# Builds ./wernix-monitor. Needs Blood 0.0.26 on PATH and wgpu-native v29 (headers + libwgpu_native.so).
#   WGPU_PREFIX=/path/to/wgpu ./build.sh [blood verb and args; default: build -o wernix-monitor]
set -eu
cd -- "$(dirname -- "$0")"
wgpu=${WGPU_PREFIX:-$HOME/.local/wgpu}
[ -f "$wgpu/include/webgpu/webgpu.h" ] || { echo "no wgpu-native in $wgpu (set WGPU_PREFIX)" >&2; exit 1; }
# Blood only lets a downloaded package read headers from system roots, one of which is
# <compiler>/../include. So the Clang wrapper lives in .toolchain/bin next to a link to the headers.
mkdir -p .toolchain/bin
ln -sfn "$wgpu/include" .toolchain/include
cat > .toolchain/bin/wgpu-clang <<W
#!/bin/sh
[ "\$1" = -v ] && exec clang "\$@"
exec clang -DUI_LINUX_HAS_WGPU=1 -isystem "$wgpu/include" -L"$wgpu/lib" -Wl,-rpath,"$wgpu/lib" "\$@"
W
chmod +x .toolchain/bin/wgpu-clang
export BLOOD_CC="$PWD/.toolchain/bin/wgpu-clang"
[ $# -gt 0 ] || set -- build -o wernix-monitor
exec blood "$@"
