#!/usr/bin/env python3
"""System calls for BLOOD programs without a runtime. BLOOD has no inline assembly, so this
generic pass (it knows nothing about the programs) edits the LLVM IR of
`blood build --emit ir`:

- every declared extern `sys_<name>` gets a body: the system call instruction, its operands
  in the ABI registers, and on macOS the error flag turned into -errno;
  with the target `darwin-ffi`, the symbol becomes the libSystem function of that name instead;
- the BLOOD function `<module>.start(argc, argv)` gets an entry point: `start_c`, a plain C
  function around it, and on Linux `entry`, which takes argc and argv from the stack and
  falls through into `start_c` (the linker script puts them in that order);
- the runtime's constructor goes (nothing of the runtime is left once dead code is stripped);
- run-time checks go, like a compiler's no-bounds-checks flag: the calls to the runtime's
  traps are removed, which leaves the `unreachable` that follows it;
- string literals lose their final NUL (BLOOD's strings carry their length);
- BLOOD's inline hints become orders (at minsize LLVM keeps one-instruction functions);
- functions are marked minsize, and the compiler's frame pointers and stack probes go.

usage: sysir.py <target> <module> <ir dir> <out dir>
targets: darwin-arm64, darwin-ffi, linux-arm64, linux-amd64
"""
import pathlib
import re
import sys

NUMBERS = {
    "darwin-arm64": dict(exit=1, read=3, write=4, socket=97, connect=98),
    "linux-arm64": dict(read=63, write=64, exit=93, socket=198, connect=203),
    "linux-amd64": dict(read=0, write=1, socket=41, connect=42, exit=60),
}
ENTRY = {
    "linux-arm64": r"ldr x0, [sp]\0Aadd x1, sp, #8",
    "linux-amd64": r"popq %rdi\0Amovq %rsp, %rsi",
}
DECLARE = re.compile(r"^declare (\w+) @sys_(\w+)\(([^)]*)\).*$", re.M)


def syscall(target, ret, name, args):
    """The definition of one sys_* function."""
    n = NUMBERS[target].get(name)
    if n is None:
        sys.exit(f"sysir.py: no system call number for {name} on {target}")
    types = [a.split()[0] for a in args.split(",") if a.strip()]
    params = ", ".join(f"{t} %{i}" for i, t in enumerate(types))
    body = []
    if target == "linux-amd64":
        regs = ["edi", "esi", "edx"], ["rdi", "rsi", "rdx"]
        ins = ["{eax}"] + ["{%s}" % regs[t != "i32"][i] for i, t in enumerate(types)]
        ops = [f"i32 {n}"] + [f"{t} %{i}" for i, t in enumerate(types)]
        code, out, clobbers = "syscall", ("{eax}", "i32"), "~{rcx},~{r11},~{memory}"
    else:
        nr, code = ("{x16}", "svc #0x80") if target == "darwin-arm64" else ("{x8}", "svc #0")
        if target == "darwin-arm64" and ret != "void":
            code += r"\0Acsneg x0, x0, x0, lo"
        ins, ops = [nr], [f"i64 {n}"]
        for i, t in enumerate(types):
            if t != "i64":
                body.append(f"%x{i} = {'ptrtoint' if t == 'ptr' else 'zext'} {t} %{i} to i64")
            ins.append("{x%d}" % i)
            ops.append(f"i64 %{'x' if t != 'i64' else ''}{i}")
        out, clobbers = ("{x0}", "i64"), "~{cc},~{memory}"
        if target == "darwin-arm64":  # the kernel also writes x1
            if len(types) > 1:
                out = "{x0},={x1}", "{i64, i64}"
            else:
                clobbers += ",~{x1}"
    cons = ",".join(["=" + out[0], *ins, clobbers])
    body.append(f'%r = call {out[1]} asm sideeffect "{code}", "{cons}"({", ".join(ops)})')
    r = "%r"
    if "," in out[1]:
        body.append(f"%r0 = extractvalue {out[1]} %r, 0")
        out, r = ("", "i64"), "%r0"
    if ret == "void":
        body.append("unreachable" if name == "exit" else "ret void")
    elif ret == out[1]:
        body.append(f"ret {ret} {r}")
    else:
        body += [f"%t = {'trunc' if ret == 'i32' else 'sext'} {out[1]} {r} to {ret}", f"ret {ret} %t"]
    return "\n  ".join([f"define internal {ret} @sys_{name}({params}) alwaysinline nounwind {{", *body]) + "\n}"


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__.split("\n\n")[-1].strip())
    target, module, src, dst = sys.argv[1:]
    start = re.compile(r'^define internal fastcc (\w+) (@"?blood\$[\w.]*%s\.start\$\w+"?)\(i64[^,]*, i64[^,)]*\)[^{\n]*' % module, re.M)
    found = 0
    for f in sorted(pathlib.Path(src).glob("*.ll")):
        ir = f.read_text()
        ir = re.sub(r' "(frame-pointer|probe-stack|stack-probe-size|warn-stack-size)"="[^"]*"', "", ir)
        ir = re.sub(r"^(attributes #\d+ = \{)", r"\1 minsize optsize", ir, flags=re.M)
        ir = re.sub(r"^@llvm\.global_ctors = .*\n", "", ir, flags=re.M)
        ir = re.sub(r"^  call void @__blood_(blame|trap_\w+)\(.*\n", "", ir, flags=re.M)
        ir = re.sub(r'^(@\.qstr_\w+ = .*)\[(\d+) x i8\] c"(.*)\\00"(.*)$',
                    lambda m: f'{m[1]}[{int(m[2]) - 1} x i8] c"{m[3]}"{m[4]}', ir, flags=re.M)
        ir = re.sub(r"^(define .*) inlinehint ", r"\1 alwaysinline ", ir, flags=re.M)
        if target == "darwin-ffi":
            ir = ir.replace("@sys_exit(", "@_exit(").replace("@sys_", "@")
            seen = set()  # the runtime may declare the same function
            ir = re.sub(r"^declare [^@\n]*(@[\w.]+)\(.*\n",
                        lambda m: "" if m[1] in seen or seen.add(m[1]) else m[0], ir, flags=re.M)
        else:
            ir = DECLARE.sub(lambda m: syscall(target, *m.groups()), ir)
        if m := start.search(ir):
            found += 1
            ir = ir[:m.end()] + "alwaysinline " + ir[m.end():]
            sect = "" if target.startswith("darwin") else ' section ".text.start_c"'
            ir += (f"\ndefine void @start_c(i64 %argc, i64 %argv) minsize optsize noreturn nounwind{sect} {{\n"
                   f"  %r = call fastcc {m[1]} {m[2]}(i64 %argc, i64 %argv)\n  unreachable\n}}\n")
            if target in ENTRY:
                ir += ('\ndefine void @entry() naked noreturn nounwind section ".text.entry" {\n'
                       f'  call void asm sideeffect "{ENTRY[target]}", ""()\n  unreachable\n}}\n')
        (pathlib.Path(dst) / f.name).write_text(ir)
    if found != 1:
        sys.exit(f"sysir.py: {module}.start(argc: u64, argv: u64) found {found} times")


if __name__ == "__main__":
    main()
