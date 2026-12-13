;; 133-byte i386 ELF that exits through libc
;; Completely vibe-coded by Claude Opus 5.5 (asked it to improve the 143-byte one)

;; Derived from Brian Raiter's 297-byte original, copyright below:
;; tiny.asm: Copyright (C) 2002 Brian Raiter <breadbox@muppetlabs.com>
;; Licensed under the terms of the GNU General Public License, either
;; version 2 or (at your option) any later version.
;;
;; To build:
;;	nasm -f bin -o tiny-i386-libc tiny-i386-libc.asm && chmod +x tiny-i386-libc

;; Three structures are stacked on top of each other:
;;   ELF header       @0
;;   program headers  @12  (PT_DYNAMIC @12, PT_INTERP @44 since e_phnum=3=PT_INTERP, PT_LOAD @76)
;;   dynamic table    @8   (every 8 bytes from 8 is a d_tag/d_val pair)

;; Anything the kernel or ld.so ignores is reused.  Dynamic tags marked
;; "junk" are values glibc doesn't recognise, so it skips them.
;; "libc.so.6" is in the ELF header
;; The reloc's r_info doubles as PT_LOAD's p_filesz.
;; Needs: no PT_GNU_STACK -> ia32 READ_IMPLIES_EXEC makes the RW segment executable,
;;        and ld.so jumping to the entry with its address in edi.

BITS 32

%define B	0x2A6A0000
		org	B			; high half of every address = 6A 2A = "push byte 42"

%define symidx	515			; symtab is placed so that entry 515 lands at offset 52
exit_ptr	equ	B + 187		; bss slot the relocation fills with &exit
 
		db	0x7F, "ELF"		; e_ident
		dw	0			;   (free)
		dd	exit_ptr		; @6  Elf32_Rel.r_offset          dyn@8: junk tag
		dw	(symidx & 0xFF) << 8 | 1	; @10 r_info: R_386_32, sym 0x?03
		dd	2			; @12 PT_DYNAMIC   (r_info hi = 2 -> sym 0x203)
		dw	2, 3			; @16 e_type e_machine / p_offset    dyn@16: junk
		dd	dyntab			; @20 e_version  / p_vaddr
		dd	_start			; @24 e_entry    / p_paddr           dyn@24: junk
		dd	12			; @28 e_phoff    / p_filesz
		db	'libc.so.6', 0		; @32 e_shoff e_flags e_ehsize / p_memsz p_flags p_align
		dw	32			; @42 e_phentsize
						; ---- PT_INTERP
		dd	3			; @44 e_phnum=3 / p_type
		dd	interp - $$		; @48 p_offset                       dyn@48: junk
		dd	B + 59			; @52 p_vaddr -> a 0 byte, i.e. "" (ld.so only strcmp()s it)
						;     also Elf32_Sym.st_name: 31 + (B+59) = B+90 = "exit"
		dd	5			; @56 p_paddr  / DT_STRTAB         / st_value
		dd	31			; @60 p_filesz / strtab = 31 (!)   / st_size   (NUL at 130)
		dd	0x11			; @64 p_memsz  / DT_REL            / st_info = GLOBAL, st_other = 0
		dd	B + 6			; @68 p_flags  / -> reloc @6
		dd	0x12			; @72 p_align  / DT_RELSZ
						; ---- PT_LOAD
		dd	1			; @76 p_type   / relsz = 1
		dd	1			; @80 p_offset / DT_NEEDED
		dw	1			; @84 p_vaddr = B+1 / needed = B+1 -> 31+B+1 = B+32 "libc.so.6"
_start:		push	byte 42			; @86 (= high half of p_vaddr)
		db	0xFF, 0x57		; @88 call [edi+0x65]  (edi = entry point, from ld.so)
exitstr:	db	'exit', 0		; @90 ...and 'e' is the 0x65 displacement.  p_paddr
		db	0			; @95 p_filesz = "it\0\0" = 0x7469      dyn@88: junk
		db	'it', 0, 0		; @96 p_memsz  = 0x7469                 dyn@96: junk
interp:		db	'/lib/ld-linux.so.2', 0	; @100 p_flags = "/lib" (low bits RWX), p_align = "/ld-"
		db	8			; @119 (free)                    dyn@104,@112: junk
		dd	6, B + 52 - 16*symidx	; @120 DT_SYMTAB
		dd	19			; @128 DT_RELENT
		db	8			; @132 = 8, rest of the dword and DT_NULL come from bss

dyntab		equ	B + 8
