# Intel HEX
@weight 1

lib-asm/ihex: chunks as records and records as chunks.  The records
written below were read from files ASMX 3.0 RC1 wrote (`asmx -o`): its
data records hold up to 32 bytes.  The checksums of the base and
boundary cases, which ASMX does not write, were worked by hand.

## writing

### a record at every gap

```lib-asm
(write (ihex-records (list (list 0x10 1) (list 0x20 2) (list 0x23 3 0x21)) 32))
```
---
    (":0100100001EE" ":0100200002DD" ":020023000321B7")

### at most SIZE bytes a record

ZMCV15.HEX writes these 42 bytes from 00CB as two records.

```lib-asm
(write (ihex-records
  (list (list 0xcb 0xc3 0x74 0x1c 0xc3 0x5c 0x1c 0xc3 0x68 0x1c 0xc3 0x7c 0x14 0xc3 0xf2 0x27 0xc3
              0x07 0x28 0xc3 0x00 0x21 0xc3 0x25 0x21 0xc3 0xb1 0x1d 0xc3 0xa4 0x1d 0xc3 0x5a
              0x1d 0xc3 0x83 0x21 0xc3 0x91 0x24 0xc3 0x23 0x1e))
  32))
```
---
    (":2000CB00C3741CC35C1CC3681CC37C14C3F227C30728C30021C32521C3B11DC3A41DC35A00" ":0A00EB001DC38321C39124C3231E0B")

### the end record, with and without a start

```lib-asm
(write (list (ihex-end ()) (ihex-end 0x100)))
```
---
    (":00000001FF" ":00010001FE")

### past 64K: a new record at the boundary, and the upper bits

```lib-asm
(write (ihex-records (list (list 0xfffe 1 2 3 4)) 32))
```
---
    (":02FFFE000102FE" ":020000040001F9" ":020000000304F7")

### a whole 64K chunk: 2048 records, each cut in one walk

```lib-asm
(def sp-zeros ((fn (self n acc) (if (= n 0) acc (self (- n 1) (pair 0 acc)))) 65536 ()))
(def sp-big (ihex-records (list (pair 0 sp-zeros)) 32))
(write (list (List length sp-big) (first sp-big) (List reduce (fn (_ a b) b) sp-big)))
```
---
    (2048 ":200000000000000000000000000000000000000000000000000000000000000000000000E0" ":20FFE000000000000000000000000000000000000000000000000000000000000000000001")

## reading

### records, CR LF, the end record

```lib-asm
(write (ihex-read ":04000000F3C3000145\r\n:01000800C92E\r\n:00000001FF\r\n"))
```
---
    (((0 243 195 0 1) (8 201)) 0)

### consecutive records make one chunk; the start from the end record

```lib-asm
(def sp-r (ihex-read (Str join "\n" (List append (ihex-records (list (list 0x100 1 2 3 4 5)) 2) (list (ihex-end 0x100))))))
(write sp-r)
```
---
    (((256 1 2 3 4 5)) 256)

### a base record, no end record

```lib-asm
(write (ihex-read ":020000021000EC\n:0100100001EE\n"))
```
---
    (((65552 1)) ())

### nothing after the end record is read

```lib-asm
(write (ihex-read ":0100100001EE\n:00000001FF\n:0100200002DD\n"))
```
---
    (((16 1)) 0)

### errors name the line

```lib-asm
(write (list (guard (e e) (ihex-read ":0100100001EE\n:0100100001EF\n"))
             (guard (e e) (ihex-read "x\n"))
             (guard (e e) (ihex-read ":010010000\n"))
             (guard (e e) (ihex-read ":0200100001ED\n"))))
```
---
    ("ihex: line 2: bad checksum" "ihex: line 1: expected :" "ihex: line 1: odd count of hex digits" "ihex: line 1: count does not match")
