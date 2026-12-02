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

  Read the other way, by bytes:

      (import lib-asm/opcodes opcode-decode)
      (opcode-decode 'zilog 'z80 (list 0xdd 0x36 0xfe 0x05)) ; (ROW (-2 5) 4)

  answers the row, its expressions' values as `opcode-encode` takes them
  (a distance signed), and the instruction's length; nil for bytes no row
  has.

- **`lib-asm/ihex`**: Intel HEX, written and read. A chunk is `(ADDRESS
  BYTE ...)`, bytes at consecutive addresses.

      (import lib-asm/ihex ihex-records ihex-end ihex-read)
      (ihex-records (list (list 0x10 1) (list 0x23 3 0x21)) 32)  ; (":0100100001EE" ":020023000321B7")
      (ihex-end 0x100)                                           ; ":00010001FE"
      (ihex-read ":0100100001EE\n:00000001FF\n")                 ; (((16 1)) 0)

  Records are strings without line endings, for the caller to join.
  Reading takes data, end, base (02, 04) and start (03, 05) records, and
  names the line of a bad one.

## Tests

    make check

runs the specs in `tests/specs` against the release `bundle.xon` declares.

## Licence

MIT No Attribution (MIT-0). See [LICENSE](LICENSE).
