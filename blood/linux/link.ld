/* One loadable segment in the 64 KB page at 0x400000. v/linux/elfgolf.py writes the ELF and
   program headers over its first CODE bytes and keeps the bytes of the header holes: the
   string literals go in the one at DATA. The code starts at CODE with `entry` (sysir.py),
   which falls through into `start_c`. The linker stops if two sections overlap. */
PHDRS { all PT_LOAD FLAGS(7); }
SECTIONS {
  .const 0x400000 + DATA : { *(.rodata .rodata.*) } :all
  .text 0x400000 + CODE : { *(.text.entry) glue_end = .; *(.text.start_c) *(.text .text.*) } :all =0
  .data : { *(.data .data.* .bss .bss.* COMMON) } :all
  /DISCARD/ : { *(.comment) *(.note .note.*) *(.eh_frame .eh_frame_hdr) *(.gnu.*) }
}
ASSERT(SIZEOF(.data) == 0, "the program has data: it would need the runtime")
ASSERT(start_c == glue_end, "start_c does not follow entry")
