; # x-lib-asm -- assembler parts for x-lang, written in x
;
; ## tests/harness.x -- what the spec harness adds to the dialect
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; The bundle kit's generator writes tests/lib/harness.gen.x: the dialect
; bundle.xon declares, the bundle's lib/ on the import path, then this file.
;
; spec-asm answers the bytes of one instruction, found by its key.
; spec-page counts the one-byte opcodes a processor has: every first byte
; that is not one of the Z80's prefixes.
(import x/type/list)
(import x/type/dict)
(import lib-asm/ihex ihex-records ihex-end ihex-read)
(import lib-asm/opcodes opcode-rows opcode-cpus opcode-spelling opcode-bytes opcode-key opcode-find opcode-encode opcode-decode)

(def spec-asm
  (fn (_ syntax cpu key . values)
    (let ((row (opcode-find syntax cpu key)))
      (if (null? row) 'none (opcode-encode syntax row values)))))

(def spec-page
  (fn (_ cpu)
    (let ((seen (Dict make)))
      (List for-each
        (fn (_ row)
          (let ((b (first (opcode-bytes row))))
            (match ((not (List includes? cpu (opcode-cpus row))) ())
                   ((pair? b) (List for-each (fn (_ k) (seen set! (| (first b) (<< k (b 2))) #t)) (List range 0 8)))
                   ((List includes? b (list 0xcb 0xdd 0xed 0xfd)) ())
                   (#t (seen set! b #t)))))
        (opcode-rows))
      (List length (seen keys)))))

; BYTES as SYNTAX spells the instruction CPU reads there: (KEY VALUES
; LENGTH), or none.
(def spec-dis
  (fn (_ syntax cpu bytes)
    (let ((hit (opcode-decode syntax cpu bytes)))
      (if (null? hit) 'none
        (list (opcode-key (opcode-spelling syntax (first hit))) (hit 1) (hit 2))))))

; A value for each kind of expression, one of each sign where it has one.
(def %spec-sample
  (fn (_ name)
    (match ((eq? name 'n) 0x12) ((eq? name 'nn) 0x3456) ((eq? name 'e) -2) ((eq? name 'd) -3)
           ((eq? name 't) 0x28) ((eq? name 'im) 2) (#t 5))))

(def %spec-slot
  (fn (_ o)
    (match ((str? o) ())
           ((symbol? o) o)
           ((str? (first o)) (first (rest o)))
           (#t (first o)))))

; Each row CPU has, encoded with sample values and decoded again: the
; keys of those that do not come back as the same row and values.
(def spec-round-trip
  (fn (_ syntax cpu)
    (List map (fn (_ row) (opcode-key (opcode-spelling syntax row)))
      (List filter
        (fn (_ row)
          (if (or (null? (opcode-spelling syntax row)) (not (List includes? cpu (opcode-cpus row)))) #f
            (let ((vals (List map %spec-sample (List reject (fn (_ s) (null? s)) (List map %spec-slot (rest (opcode-spelling syntax row)))))))
              (let ((hit (opcode-decode syntax cpu (opcode-encode syntax row vals))))
                (not (and (pair? hit) (eq? (first hit) row) (equal? (hit 1) vals)))))))
        (opcode-rows)))))
