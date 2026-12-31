# tiny-binaries

How small can a binary get? A hello world and a small TCP client, written in C, Go, Rust, V
and BLOOD, built for macOS arm64 and Linux arm64/amd64, from the plain release build down to the
smallest file that still passes the tests.

The rules are in [SPEC.md](SPEC.md). Every size below is a binary that passed `scripts/check.py`
on its platform.

## Results

<!-- results:start -->
### Smallest passing binary per language (bytes)

**hello**

| Language | darwin-arm64 | linux-arm64 | linux-amd64 |
|---|---:|---:|---:|
| C | 16,384 (`extreme`) | 136 (`extreme`) | 126 (`extreme`) |
| Go | 16,384 (`extreme`) | 132 (`extreme`) | 125 (`extreme`) |
| Rust | 16,384 (`extreme`) | 124 (`extreme`) | 123 (`extreme`) |
| V | 16,384 (`extreme`) | 132 (`extreme`) | 124 (`extreme`) |
| BLOOD | 16,384 (`extreme`) | 136 (`extreme`) | 126 (`extreme`) |
| Assembly | 16,384 (`extreme`) | 132 (`extreme`) | 116 (`extreme`) |

**tcp**

| Language | darwin-arm64 | linux-arm64 | linux-amd64 |
|---|---:|---:|---:|
| C | 16,384 (`extreme`) | 316 (`extreme`) | 281 (`extreme`) |
| Go | 16,384 (`extreme`) | 300 (`extreme`) | 268 (`extreme`) |
| Rust | 16,384 (`extreme`) | 18,848 (`optimized`) | 17,432 (`optimized`) |
| V | 16,384 (`extreme`) | 304 (`extreme`) | 237 (`extreme`) |
| BLOOD | 16,384 (`extreme`) | 304 (`extreme`) | 257 (`extreme`) |
| Assembly | 16,384 (`extreme`) | 304 (`extreme`) | 227 (`extreme`) |

### All variants (bytes)

**hello**

| Language | Variant | darwin-arm64 | linux-arm64 | linux-amd64 |
|---|---|---:|---:|---:|
| C | `default` | 33,440 | 70,432 | 15,952 |
| C | `extreme` | 16,384 | 136 | 126 |
| C | `extreme-strict` | 16,516 | - | - |
| C | `optimized` | 33,232 | 2,144 | 1,792 |
| C | `static` | - | 6,948 | 5,228 |
| Go | `default` | 2,429,714 | 2,341,949 | 2,342,457 |
| Go | `extreme` | 16,384 | 132 | 125 |
| Go | `extreme-ffi` | 16,395 | - | - |
| Go | `optimized` | 1,445,105 | 1,303,840 | 1,344,594 |
| Go | `tinygo` | 49,757 | 15,392 | 13,200 |
| Go | `upx` | - | 391,724 | 450,448 |
| Rust | `default` | 434,976 | 468,872 | 444,768 |
| Rust | `extreme` | 16,384 | 124 | 123 |
| Rust | `extreme-ffi` | 16,395 | - | - |
| Rust | `extreme-strict` | 16,516 | - | - |
| Rust | `optimized` | 33,625 | 10,648 | 9,872 |
| V | `default` | 129,616 | 152,304 | 138,456 |
| V | `extreme` | 16,384 | 132 | 124 |
| V | `extreme-ffi` | 16,395 | - | - |
| V | `extreme-strict` | 16,516 | - | - |
| V | `optimized` | 33,069 | 3,552 | 2,912 |
| BLOOD | `default` | 119,066 | 85,040 | 82,408 |
| BLOOD | `optimized` | 66,477 | 50,192 | 48,920 |
| BLOOD | `extreme` | 16,384 | 136 | 126 |
| BLOOD | `extreme-strict` | 16,516 | - | - |
| BLOOD | `extreme-ffi` | 16,405 | - | - |
| Assembly | `default` | 16,864 | 936 | 4,704 |
| Assembly | `extreme` | 16,384 | 132 | 116 |
| Assembly | `optimized` | 16,672 | 166 | 167 |

**tcp**

| Language | Variant | darwin-arm64 | linux-arm64 | linux-amd64 |
|---|---|---:|---:|---:|
| C | `default` | 34,088 | 70,952 | 16,512 |
| C | `extreme` | 16,384 | 316 | 281 |
| C | `extreme-strict` | 16,516 | - | - |
| C | `optimized` | 33,776 | 3,400 | 2,968 |
| C | `static` | - | 36,148 | 23,948 |
| Go | `default` | 3,343,538 | 3,332,090 | 3,455,381 |
| Go | `extreme` | 16,384 | 300 | 268 |
| Go | `extreme-ffi` | 16,398 | - | - |
| Go | `optimized` | 2,019,453 | 1,938,080 | 2,005,682 |
| Go | `tinygo` | - | 138,184 | 162,560 |
| Go | `upx` | - | 551,588 | 632,356 |
| Rust | `default` | 456,416 | 473,512 | 458,736 |
| Rust | `extreme` | 16,384 | fail | fail |
| Rust | `extreme-ffi` | 16,398 | - | - |
| Rust | `extreme-strict` | 16,516 | - | - |
| Rust | `optimized` | 33,753 | 18,848 | 17,432 |
| V | `default` | 236,280 | 307,272 | 272,872 |
| V | `extreme` | 16,384 | 304 | 237 |
| V | `extreme-ffi` | 16,398 | - | - |
| V | `extreme-strict` | 16,516 | - | - |
| V | `optimized` | 66,301 | 71,448 | 70,080 |
| BLOOD | `default` | 386,792 | 382,384 | 371,056 |
| BLOOD | `optimized` | 214,765 | 221,944 | 231,064 |
| BLOOD | `extreme` | 16,384 | 304 | 257 |
| BLOOD | `extreme-strict` | 16,516 | - | - |
| BLOOD | `extreme-ffi` | 16,434 | - | - |
| Assembly | `default` | 16,984 | 1,440 | 5,184 |
| Assembly | `extreme` | 16,384 | 304 | 227 |
| Assembly | `optimized` | 16,672 | 454 | 432 |

### Variants

**BLOOD**

- `default`: blood build of the idiomatic std source, no option
- `optimized`: same source, flags only: --opt z --lto full and linker flags, then strip and sstrip (Linux) or machostrip.py (macOS)
- `extreme`: BLOOD source without its runtime or std I/O, compiled to LLVM IR; a generic pass turns the declared sys_* functions into system calls and adds the entry point, clang compiles it, generic tools write the headers
- `extreme-strict`: macOS: same program as extreme, a layout that codesign --verify --strict accepts
- `extreme-ffi`: macOS: same source as extreme, libSystem functions through FFI instead of system calls
<!-- results:end -->

## Running it

You need an Apple Silicon Mac with Docker (OrbStack works) for the Linux builds.

```bash
docker build --platform linux/arm64 -t tiny-binaries:arm64 docker
docker build --platform linux/amd64 -t tiny-binaries:amd64 docker
scripts/run.sh                      # build and test everything
scripts/run.sh -p linux-amd64 c     # one platform, one language
scripts/vm-amd64.sh out/linux-amd64/c   # same tests on a real x86_64 kernel (qemu)
scripts/report.py                   # refresh the tables above
```

The macOS builds need the toolchains on the host: Xcode command line tools, Go, Rust (with
rustup for nightly), [V](https://vlang.io), [TinyGo](https://tinygo.org) and
[BLOOD](https://blood-lang.org) 0.0.28 (`blood` on the `PATH`).
