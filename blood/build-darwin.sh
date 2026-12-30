#!/usr/bin/env bash
# BLOOD variants for darwin-arm64. Usage: build-darwin.sh <outdir>
# What each variant does, and why: README.md.
set -uo pipefail
out=$(cd "$1" && pwd); here=$(cd "$(dirname "$0")" && pwd); status=0
tools=$here/../v/darwin # machostrip.py and machopack.py, which know nothing about V
tmp=$(mktemp -d "${TMPDIR:-/tmp}/tiny-binaries-blood.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

# optimized: the default sources, flags and generic post-link steps only.
opt_ld="-Wl,-dead_strip -Wl,-dead_strip_dylibs -Wl,-x -Wl,-no_data_const -Wl,-exported_symbols_list,/dev/null
  -Wl,-no_function_starts -Wl,-no_data_in_code_info -Wl,-no_source_version
  -Wl,-rename_section,__TEXT,__const,__DATA,__const -Wl,-no_fixup_chains -Wl,-bind_at_load"

# extreme*: LLVM IR from BLOOD, sysir.py, then clang and ld without the runtime.
xflags=(-Oz -flto -w -nostdlib -lSystem -Wl,-e,_start_c -Wl,-dead_strip -Wl,-x -Wl,-no_function_starts
  -Wl,-no_data_in_code_info -Wl,-no_source_version -Wl,-exported_symbols_list,/dev/null)

# bare <target> <program> <output> [ld flags...]
bare() {
  local target=$1 p=$2 bin=$3
  shift 3
  rm -rf "$tmp/ir" && mkdir "$tmp/ir" &&
    python3 "$here/sysir.py" "$target" "$p" "$tmp/$p.ir" "$tmp/ir" &&
    cc -x ir "$tmp"/ir/*.ll -x none "${xflags[@]}" "$@" -o "$bin"
}

for p in hello tcp; do
  (cd "$here/src" && blood build "$p.main" -o "$out/$p-default") || status=1

  { (cd "$here/src" && BLOOD_CC=$here/flags-clang TINY_LDFLAGS=$opt_ld \
      blood build "$p.main" --opt z --lto full -o "$tmp/$p-optimized") &&
    python3 "$tools/machostrip.py" "$tmp/$p-optimized" "$out/$p-optimized" &&
    codesign --verify --strict "$out/$p-optimized"; } || status=1

  (cd "$here/extreme" && blood build "$p.main" --emit ir -o "$tmp/$p.ir") || { status=1; continue; }

  # Raw system calls, folded into one page (v/darwin/README.md explains the floor and the
  # signature of extreme and extreme-strict).
  { bare darwin-arm64 "$p" "$tmp/$p-extreme" &&
    python3 "$tools/machopack.py" "$tmp/$p-extreme" "$out/$p-extreme" &&
    codesign --verify --no-strict "$out/$p-extreme" &&
    python3 "$tools/machopack.py" --strict "$tmp/$p-extreme" "$out/$p-extreme-strict" &&
    codesign --verify --strict "$out/$p-extreme-strict"; } || status=1

  # The same source with libSystem's functions in place of the system calls.
  { bare darwin-ffi "$p" "$tmp/$p-extreme-ffi" -Wl,-no_fixup_chains -Wl,-bind_at_load &&
    python3 "$tools/machopack.py" "$tmp/$p-extreme-ffi" "$out/$p-extreme-ffi" &&
    codesign --verify --no-strict "$out/$p-extreme-ffi"; } || status=1
done
exit $status
