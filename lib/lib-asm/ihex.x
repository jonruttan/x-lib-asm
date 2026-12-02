; # x-lib-asm -- assembler parts for x-lang, written in x
;
; ## lib/lib-asm/ihex.x -- Intel HEX, read and written
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; Bytes at addresses as Intel HEX records and back.  A chunk is (ADDRESS
; BYTE ...), bytes at consecutive addresses.  A record is one line,
;
;   :LLAAAATT DD... CC
;
; LL the count of data bytes, AAAA the address, TT the type, CC the byte
; that makes the record's bytes sum to 0 modulo 256, all in upper-case hex.
; The types: 00 data, 01 end, 02 and 04 the base of the addresses that
; follow (a segment, times 16, and the upper 16 bits), 03 and 05 a start
; address (segment and offset, and 32 bits).
;
; ihex-records gives the data records of CHUNKS, at most SIZE bytes each,
; a new one at every gap and at every 64K boundary, with a 04 record
; where the upper 16 bits change.  ihex-end gives the end record, START in
; its address field as assemblers write it, or 0000.  Each record is a
; string without a line ending: the caller joins them as it needs.
;
; ihex-read gives (CHUNKS START) for a text of records, each chunk as long
; as its bytes are consecutive; START is a 03 or 05 record's address, else
; the end record's address field, else nil.  A text may have no end
; record; what follows one is not read.  Lines end in LF or CR LF.  A bad
; record is an error naming its line.

(module lib-asm/ihex)
(import x/type/list)
(import x/type/str)
(import x/sys/gc)
(import x/core/doors char->int str-byte-ref)

; --- writing ---

(def %digits "0123456789ABCDEF")
(def %hex2 (fn (_ b) (Str8 append (Str8 sub (>> b 4) 1 %digits) (Str8 sub (& b 15) 1 %digits))))

(def %record
  (fn (_ type address bytes)
    (let ((head (list (List length bytes) (& (>> address 8) 255) (& address 255) type)))
      (let ((all (List append head bytes)))
        (Str join "" (List append (list ":") (List map %hex2 all)
                                  (list (%hex2 (& (- 256 (& (List fold + 0 all) 255)) 255)))))))))

(def %base-record (fn (_ base) (%record 4 0 (list (& (>> base 8) 255) (& base 255)))))

; At most K of BYTES: (TAKEN COUNT . REST), in one walk.
(def %cut
  (fn (self bs k taken n)
    (if (or (= n k) (null? bs)) (pair (List reverse taken) (pair n bs))
      (self (rest bs) k (pair (first bs) taken) (+ n 1)))))

; Records written between collections: x collects only where asked.
(def %collect-every 256)

; Records for one chunk, newest first onto ACC, N written so far; answers
; (BASE ACC N).  A record ends at SIZE bytes or at the end of a 64K
; segment.
(def %chunk-records
  (fn (self address bytes size base acc n)
    (if (null? bytes) (list base acc n)
      (let ((up (>> address 16)) (room (- 65536 (& address 65535))))
        (let ((cut (%cut bytes (if (<= size room) size room) () 0))
              (acc (if (= up base) acc (pair (%base-record up) acc))))
          (when (= (% n %collect-every) (- %collect-every 1)) (Heap collect))
          (self (+ address (first (rest cut))) (rest (rest cut)) size up
                (pair (%record 0 (& address 65535) (first cut)) acc) (+ n 1)))))))

; The data records of CHUNKS, at most SIZE bytes each.
(def ihex-records
  (fn (_ chunks size)
    ((fn (self cs base acc n)
       (if (null? cs) (List reverse acc)
         (let ((r (%chunk-records (first (first cs)) (rest (first cs)) size base acc n)))
           (self (rest cs) (first r) (r 1) (r 2)))))
     chunks 0 () 0)))

; The end record, START (nil for none) in its address field.
(def ihex-end (fn (_ start) (%record 1 (if (null? start) 0 (& start 65535)) ())))

; --- reading ---

(def %hex-value
  (fn (_ c)
    (match ((and (>= c 48) (<= c 57)) (- c 48))
           ((and (>= c 65) (<= c 70)) (- c 55))
           ((and (>= c 97) (<= c 102)) (- c 87))
           (#t ()))))

(def %fail (fn (_ line what) (error (Str8 append "ihex: line " (Str8 str line) ": " what))))

; The bytes of the record whose : is at I-1, and the index after them.
(def %record-bytes
  (fn (_ text i n line)
    ((fn (self i acc)
       (let ((hi (if (< i n) (%hex-value (char->int (str-byte-ref text i))) ())))
         (if (null? hi) (pair (List reverse acc) i)
           (let ((lo (if (< (+ i 1) n) (%hex-value (char->int (str-byte-ref text (+ i 1)))) ())))
             (if (null? lo) (%fail line "odd count of hex digits")
               (self (+ i 2) (pair (+ (* hi 16) lo) acc)))))))
     i ())))

(def %word (fn (_ bs) (+ (* (first bs) 256) (first (rest bs)))))

; Chunks are kept as (END . BYTES-NEWEST-FIRST) while reading.
(def %add
  (fn (_ chunks address data)
    (match ((null? data) chunks)
          ((and (pair? chunks) (= (first (first chunks)) address))
           (pair (pair (+ address (List length data)) (List append (List reverse data) (rest (first chunks)))) (rest chunks)))
          (#t (pair (pair (+ address (List length data)) (List reverse data)) chunks)))))

(def %chunks
  (fn (_ chunks)
    (List reverse
      (List map (fn (_ c) (let ((bs (List reverse (rest c)))) (pair (- (first c) (List length bs)) bs))) chunks))))

(def %check!
  (fn (_ line bs)
    (when (< (List length bs) 5) (%fail line "record too short"))
    (unless (= (List length bs) (+ (first bs) 5)) (%fail line "count does not match"))
    (unless (= (& (List fold + 0 bs) 255) 0) (%fail line "bad checksum"))))

; The record whose : is at I: (go NEXT BASE CHUNKS START), or (end CHUNKS
; START) at an end record.  START is a 03 or 05 record's address, or nil.
(def %read-record
  (fn (_ text n i line base chunks start)
    (let ((r (%record-bytes text (+ i 1) n line)))
      (let ((bs (first r)) (next (rest r)))
        (%check! line bs)
        (let ((address (%word (rest bs))) (type (bs 3)) (data (List take (first bs) (List drop 4 bs))))
          (match ((= type 0) (list 'go next base (%add chunks (+ base address) data) start))
                 ((= type 1) (list 'end chunks (if (null? start) address start)))
                 ((= type 2) (list 'go next (* (%word data) 16) chunks start))
                 ((= type 4) (list 'go next (* (%word data) 65536) chunks start))
                 ((= type 3) (list 'go next base chunks (+ (* (%word data) 16) (%word (rest (rest data))))))
                 ((= type 5) (list 'go next base chunks (+ (* (%word data) 65536) (%word (rest (rest data))))))
                 (#t (%fail line (Str8 append "unknown record type " (%hex2 type))))))))))

(def %read
  (fn (self text n i line base chunks start)
    (if (>= i n) (list (%chunks chunks) start)
      (let ((c (char->int (str-byte-ref text i))))
        (match ((= c 10) (self text n (+ i 1) (+ line 1) base chunks start))
               ((or (= c 13) (= c 32) (= c 9)) (self text n (+ i 1) line base chunks start))
               ((not (= c 58)) (%fail line "expected :"))
               (#t (let ((r (%read-record text n i line base chunks start)))
                     (if (eq? (first r) 'end) (list (%chunks (r 1)) (r 2))
                       (self text n (r 1) line (r 2) (r 3) (r 4))))))))))

; (CHUNKS START) for TEXT.
(def ihex-read (fn (_ text) (%read text (Str8 length text) 0 1 0 () ())))

(provide lib-asm/ihex ihex-records ihex-end ihex-read)
