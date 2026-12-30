# BLOOD

[BLOOD](https://blood-lang.org) 0.0.28, on macOS arm64, Linux arm64 and Linux amd64. Built by
`blood/build.sh`; the sizes are in the [main README](../README.md).

| Path | What it is |
|---|---|
| `src/` | the idiomatic source, for `default` and `optimized` |
| `extreme/` | the source of the `extreme*` variants, the same for every platform |
| `sysir.py` | generic pass on BLOOD's LLVM IR: system calls, entry point, size attributes |
| `flags-clang` | clang wrapper that adds linker flags (`BLOOD_CC`) |
| `linux/link.ld` | one segment, literals in an ELF header hole |

## default and optimized

`default` is `blood build`, with no option. `optimized` adds `--opt z --lto full`. BLOOD has no option
for linker flags, so `BLOOD_CC` points to `flags-clang`, which passes `$TINY_LDFLAGS` when it
links. With `--lto`, BLOOD wants a driver whose name ends in `clang`, hence the name. What is left
is BLOOD's runtime.

## extreme

BLOOD has no inline assembly. The program declares its system calls as foreign functions:

```
extern service Sys {
    fn write(fd: i32, buf: [u8]) -> i32 = "sys_write"
```

`blood build --emit ir` writes LLVM IR, then `sysir.py` edits it. The script knows nothing about the
programs, and the only assembly it adds is what SPEC.md allows:

- each `sys_*` declaration gets a body: the system call instruction with its operands in the ABI
  registers, and on macOS the error flag turned into `-errno`;
- `start(argc, argv)` gets an entry point; on Linux two instructions read `argc` and `argv` from
  the stack;
- the runtime's constructor goes, and so do the calls to its traps (null pointer checks), like
  a no-bounds-checks flag;
- literals lose their final NUL, inline hints become `alwaysinline`, functions become `minsize`.

Clang compiles the result. The last step uses the tools of the V entry, which work on any
binary: `v/linux/elfgolf.py` for the ELF headers, `v/darwin/machopack.py` for the Mach-O. The
loader behaviours they rely on are in [v/linux/README.md](../v/linux/README.md) and
[v/darwin/README.md](../v/darwin/README.md), with the reason for the 16,384-byte floor on macOS.

### tcp

- The socket's protocol is `argc - 3`: 0 with two arguments, negative with fewer, which
  `socket()` refuses.
- One loop reads the arguments from last to first and does `x = x << 8 | number` at each `.` and
  at the end of each one. After five numbers, `x` byte-swapped is the `sockaddr_in`.
- `fd | connect(...)` stays the descriptor on success and is negative on an error. The next
  `read` then fails, and its error is the exit status.
- `argv[0]` and `argv[1]` are free once parsed. That memory holds the address, then the
  request `hello\n` (stored as one integer), then the reply.

`extreme-ffi` (macOS) is the same source: `sysir.py` renames `sys_write` to libSystem's `write`, and so
on, so the variant contains no assembly at all.

## Building on Linux amd64

The x86_64 compiler needs an x86-64-v3 CPU (AVX2). Rosetta has none, so on a Mac the Docker image
runs the compiler in qemu-user: the build takes a few minutes instead of seconds.
