# Instructions read from their bytes
@weight 1

lib-asm/opcodes: opcode-decode, the table read by bytes.  spec-dis answers
(KEY VALUES LENGTH) or none.  The bytes are ASMX 3.0 RC1's for the
instruction the key spells (`asmx -l -C Z80`, `-C 8080`, `-C 8085`).

## each row, there and back

### every row, encoded and decoded, is itself again

```lib-asm
(write (list (spec-round-trip 'zilog 'z80) (spec-round-trip 'intel 'i8080) (spec-round-trip 'intel 'i8085)))
```
---
    (() () ())

## Zilog

### an index register's distance is signed, and comes before a field

```lib-asm
(write (list (spec-dis 'zilog 'z80 (list 0xdd 0x36 0xfe 0x05)) (spec-dis 'zilog 'z80 (list 0xfd 0xcb 0x01 0x7e))))
```
---
    (("LD (IX#),#" (-2 5) 4) ("BIT #,(IY#)" (7 1) 4))

### a relative jump's distance, an interrupt mode, a restart's address

```lib-asm
(write (list (spec-dis 'zilog 'z80 (list 0x10 0xfe)) (spec-dis 'zilog 'z80 (list 0x20 0x03))
             (spec-dis 'zilog 'z80 (list 0xed 0x5e)) (spec-dis 'zilog 'z80 (list 0xff))))
```
---
    (("DJNZ #" (-2) 2) ("JR NZ,#" (3) 2) ("IM #" (2) 2) ("RST #" (56) 1))

### a word, low byte first; the bytes after an instruction are not read

```lib-asm
(write (list (spec-dis 'zilog 'z80 (list 0xed 0x4b 0x34 0x12 0x00)) (spec-dis 'zilog 'z80 (list 0x2a 0x34 0x12))))
```
---
    (("LD BC,(#)" (4660) 4) ("LD HL,(#)" (4660) 3))

## Intel

### a restart's number, a condition in the mnemonic

```lib-asm
(write (list (spec-dis 'intel 'i8080 (list 0xff)) (spec-dis 'intel 'i8080 (list 0xc2 0x00 0x01))
             (spec-dis 'intel 'i8080 (list 0x36 0x05))))
```
---
    (("RST #" (7) 1) ("JNZ #" (256) 3) ("MVI M,#" (5) 2))

### RIM is the 8085's; on the 8080 20 is no instruction

```lib-asm
(write (list (spec-dis 'intel 'i8085 (list 0x20)) (spec-dis 'intel 'i8080 (list 0x20))))
```
---
    (("RIM" () 1) none)

## none

### bytes no row has, and too few bytes

```lib-asm
(write (list (spec-dis 'zilog 'z80 (list 0xed 0x4e)) (spec-dis 'zilog 'z80 (list 0xdd 0x00))
             (spec-dis 'zilog 'z80 (list 0xc3 0x00)) (spec-dis 'zilog 'z80 ())))
```
---
    (none none none none)
