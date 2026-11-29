# x-lib-asm

Assembler parts for [x-lang](https://github.com/jonruttan/x-lang), written
in x: the library `lib-asm`. It holds what an assembler, a disassembler and a
linker are built from, for programs that need one of those parts and not
the whole tool.

    (requires-bundle "lib-asm" "VERSION" "jonruttan/x-lib-asm")

## Modules

- **`lib-asm/opcodes`**: every documented instruction of the 8080, the 8085 and
  the Z80 in one table. A row holds the instruction's Zilog spelling
  (`LD A,n`), its Intel spelling (`MVI A,n`), its bytes and the processors
  that have it.

      (import lib-asm/opcodes opcode-find opcode-encode)
      (opcode-encode 'zilog (opcode-find 'zilog 'z80 "LD A,#") (list 5))   ; (62 5)
      (opcode-encode 'intel (opcode-find 'intel 'i8080 "MVI A,#") (list 5)) ; (62 5)

  A key is the spelling with each expression left out: `"LD A,(#)"`,
  `"BIT #,(IX#)"`, `"JNZ #"`.

## Tests

    make check

runs the specs in `tests/specs` against the release `bundle.xon` declares.

## Licence

MIT No Attribution (MIT-0). See [LICENSE](LICENSE).
