;; 235-byte x86-64 ELF that exits with exit status 42 through glibc
;; Completely vibe-coded by Claude Opus 5.5

;; To build:
;;	nasm -f bin -o tiny-return-42-x86-64-glibc tiny-return-42-x86-64-glibc.asm && chmod +x tiny-return-42-x86-64-glibc

;;   ELF header       @0
;;   program headers  @50  (PT_INTERP @50, PT_DYNAMIC @106, PT_LOAD @162; e_phnum = 3)
;;   dynamic table    @74  (every 16 bytes from 74 is a d_tag/d_val pair)
;;   Elf64_Sym        @20  (index 3)
;;   Elf64_Rela       @38, @62  (two of them: RELASZ = 47; the second is R_X86_64_NONE)
;;
;;   - the GOT slot is the first 8 bytes of the file: "\x7fELF\0lib" gets overwritten with &exit
;;     once the kernel and ld.so are done reading it
;;   - r_info's symbol index (high dword) is PT_INTERP's p_type: sym 3
;;   - st_info is e_entry's low byte, 0x71 (bind 7: glibc only rejects STB_LOCAL)
;;   - code sits in PT_DYNAMIC's p_flags/p_offset; it reaches back to the slot with call [r12-0x71]
;;   - PT_LOAD has filesz = memsz = ~1 GB (it's DT_RELA's value): equal sizes mean no padzero,
;;     and the file mapping past EOF is never touched
;; Dynamic tags marked "junk" are values glibc doesn't recognise, so it skips them.

BITS 64

%define B       0x3C000000
        org     B


slot:   db      0x7F, "ELF"             ; @0  e_ident / GOT slot (8 bytes)
        db      0                       ; @4
libc:   db      'libc.so.6', 0          ; @5  strtab + 0 (the last 3 bytes of the slot are its "lib")
        db      0                       ; @15
        dw      2, 0x3E                 ; @16 e_type e_machine
                                        ; ---- Elf64_Sym @20 (index 3)
        dd      exit_name - strtab      ; @20 e_version / st_name = 0xCE
        dq      _start                  ; @24 e_entry / st_info = 0x71, st_other = 0, st_shndx, st_value...
        dw      phdrs - $$              ; @32 e_phoff = 50
        dd      0                       ; @34
                                        ; ---- Elf64_Rela #1 @38
rela:   dq      slot                    ; @38 r_offset (shares 2 zero bytes with e_phoff)   / sym: st_size
        dd      7                       ; @46 r_info low: R_X86_64_JUMP_SLOT
                                        ; ---- PT_INTERP
phdrs:  dd      3                       ; @50 p_type / r_info high: sym index 3 -> symtab + 72 = @20
        dw      56                      ; @54 p_flags low  = e_phentsize / r_addend (ignored)
        dw      3                       ; @56 p_flags high = e_phnum
        dq      interp - $$             ; @58 p_offset = 131
        dq      B + 0x141               ; @66 p_vaddr -> zeros past EOF, i.e. "" (ld.so only strcmp()s it)
                                        ;     rela #2 @62: its r_info type (@70) is this field's high dword = 0 = NONE
dynamic:
        dq      8                       ; @74  p_paddr  / DT_RELASZ
        dq      47                      ; @82  p_filesz / relasz = 47 -> 2 relocs, @38 and @62
                                        ;      (kernel wants byte 131+47-1 = 177 to be NUL: it's in PT_LOAD's p_offset)
        dq      9                       ; @90  p_memsz  / DT_RELAENT
        dq      24                      ; @98  p_align  / relaent
                                        ; ---- PT_DYNAMIC
        dd      2                       ; @106 p_type / dyn@106: junk tag 0x6A00000000000002
        db      0, 0, 0                 ; @110 p_flags...
_start: push    byte 42                 ; @113 ...p_flags high byte, p_offset (junk)
        pop     rdi
        call    [r12 + slot - _start]   ; @116 41 FF 54 24 8F -> slot @0
        db      0                       ; @121
        dq      dynamic                 ; @122 p_vaddr = B+74 / junk tag
        db      0                       ; @130 p_paddr... / junk
interp: db      '/lib64/ld-linux-x86-64.so.2', 0   ; @131 rest of PT_DYNAMIC / dyn@138,@154: junk
        db      0, 0, 0                 ; @159
                                        ; ---- PT_LOAD
        dd      1                       ; @162 p_type  / (with p_flags) dyn@154's d_val (junk)
        dd      7                       ; @166 p_flags RWX
        dq      5                       ; @170 p_offset / DT_STRTAB
        dq      strtab                  ; @178 p_vaddr = B+5 / strtab
        dq      7                       ; @186 p_paddr  / DT_RELA
        dq      rela                    ; @194 p_filesz / rela = B+38
        dq      rela                    ; @202 p_memsz  / junk tag
        db      0                       ; @210 p_align...
exit_name: db   'exit', 0               ; @211 ...p_align, strtab + 0xCE
        dw      0                       ; @216
        dq      6                       ; @218 DT_SYMTAB
        dq      symtab                  ; @226 symtab = B-0x34, so entry 3 lands on @20
        db      1                       ; @234 DT_NEEDED; the tag's last bytes, its d_val (0 -> "libc.so.6" @5)
                                        ;      and the DT_NULL come from the page

strtab  equ     B + 5
symtab  equ     B + 20 - 3*24
