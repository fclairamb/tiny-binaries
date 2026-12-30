#!/usr/bin/env bash
# BLOOD variants for linux-arm64 and linux-amd64. Usage: build-linux.sh <outdir>
# What each variant does, and why: README.md.
set -uo pipefail
out=$(cd "$1" && pwd); here=$(cd "$(dirname "$0")" && pwd); status=0
golf=$here/../v/linux/elfgolf.py # knows nothing about V
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# optimized: the default sources, flags and generic post-link steps only.
opt_ld="-Wl,--gc-sections -Wl,--icf=all -Wl,-O2 -Wl,--as-needed -Wl,-z,norelro -Wl,-z,noseparate-code
  -Wl,--hash-style=gnu -Wl,--build-id=none -Wl,--no-eh-frame-hdr"

# extreme: LLVM IR from BLOOD, sysir.py, clang, then our own ELF headers.
xflags=(-Oz -fno-pic -fomit-frame-pointer -mgeneral-regs-only -mllvm -disable-lsr -w)
case $(uname -m) in
  x86_64) arch=amd64 xflags+=(-mstack-alignment=8 -mtune=znver3 -mllvm -regalloc=basic) ;;
  aarch64) arch=arm64 xflags+=(-mcmodel=tiny) ;;
  *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;;
esac

build() {
  local p=$1 layout data entry code bad=0
  (cd "$here/src" && blood build "$p.main" -o "$out/$p-default") || bad=1

  { (cd "$here/src" && BLOOD_CC=$here/flags-clang TINY_LDFLAGS=$opt_ld \
      blood build "$p.main" --opt z --lto full -o "$tmp/$p-optimized") &&
    strip -s -R .comment -R .note.gnu.build-id -R .note.ABI-tag -R .gnu.version "$tmp/$p-optimized" &&
    sstrip "$tmp/$p-optimized" && cp "$tmp/$p-optimized" "$out/$p-optimized"; } || bad=1

  # The header layout, and where the literals go. hello needs no argc and argv, so no `entry`.
  case $p in
    hello) layout=o56a data=40 entry=start_c ;;
    tcp) layout=o48a data=72 entry=entry ;;
  esac
  mkdir "$tmp/$p.sys" &&
    code=$(python3 "$golf" -l "$layout" -H) &&
    (cd "$here/extreme" && blood build "$p.main" --emit ir -o "$tmp/$p.ir") &&
    python3 "$here/sysir.py" "linux-$arch" "$p" "$tmp/$p.ir" "$tmp/$p.sys" &&
    llvm-link "$tmp/$p.sys"/*.ll -o "$tmp/$p.bc" &&
    opt -passes=internalize,globaldce -internalize-public-api-list=start_c,entry "$tmp/$p.bc" -o "$tmp/$p.dce.bc" &&
    clang "${xflags[@]}" -ffunction-sections -fdata-sections -c -x ir "$tmp/$p.dce.bc" -o "$tmp/$p.o" &&
    ld.lld --no-relax -static --build-id=none --gc-sections -T "$here/linux/link.ld" --defsym=DATA="$data" \
      --defsym=CODE="$code" -e "$entry" "$tmp/$p.o" -o "$tmp/$p.elf" &&
    python3 "$golf" -l "$layout" "$tmp/$p.elf" "$out/$p-extreme" || bad=1
  return $bad
}

# both programs at once: BLOOD is slow under emulation
build hello & hello=$!
build tcp || status=1
wait $hello || status=1
exit $status
