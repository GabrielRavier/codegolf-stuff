;; 148-byte i386 ELF that exits through libc
;; Completely vibe-coded by Claude Opus 5.5 (first shot)

;; Derived from Brian Raiter's 297-byte original, copyright below:
;; tiny.asm: Copyright (C) 2002 Brian Raiter <breadbox@muppetlabs.com>
;; Licensed under the terms of the GNU General Public License, either
;; version 2 or (at your option) any later version.
;;
;; To build:
;;	nasm -f bin -o tiny-i386-libc tiny-i386-libc.asm && chmod +x tiny-i386-libc

;; Three structures stacked:
;;   ELF header       @0
;;   program headers  @44  (PT_INTERP @44 since e_phnum=3=PT_INTERP, PT_LOAD @76, PT_DYNAMIC @108)
;;   dynamic table    @4   (every 8 bytes from 4 is a d_tag/d_val pair)
;; Tags marked "junk" are values glibc doesn't recognise, so it skips them.
;; Needs: no PT_GNU_STACK -> ia32 READ_IMPLIES_EXEC makes the RW segment executable,
;;        and ld.so jumping to the entry with its address in edi.

BITS 32
%define B	0x30000
		org	B
 
		db	0x7F, "ELF"		; e_ident
		dd	0x11			; @4   DT_REL
		dd	reloc			; @8   -> reloc @32
part2:		db	0xFF, 0x57, 0x28, 0	; @12  call [edi+0x28]           (dyn: junk tag)
		dw	2, 3			; @16  e_type e_machine
		dd	5			; @20  e_version / DT_STRTAB
		dd	_start			; @24  e_entry   / strtab base = entry (B+112)
		dd	44			; @28  e_phoff                   (dyn: junk tag 44)
reloc:		dd	exit_ptr		; @32  e_shoff / Elf32_Rel.r_offset (bss slot)
		dd	0x101			; @36  e_flags / r_info: sym 1, R_386_32 (dyn: junk tag)
		dw	0			; @40  e_ehsize
		dw	32			; @42  e_phentsize
						; ---- PT_INTERP
		dd	3			; @44  e_phnum=3 / p_type      / DT_PLTGOT (harmless)
		dd	interp - $$		; @48  p_offset
		dd	interp			; @52  p_vaddr                 (dyn: junk tag)
sym:		dd	exitstr - _start	; @56  p_paddr / Elf32_Sym.st_name (sym 1; symtab = B+40)
		dd	19			; @60  p_filesz / DT_RELENT    / st_value
		dd	8			; @64  p_memsz  / relent = 8   / st_size
		dd	0x12			; @68  p_flags  / DT_RELSZ     / st_info = GLOBAL FUNC
		dd	1			; @72  p_align  / relsz = 1
						; ---- PT_LOAD
		dd	1			; @76  p_type   / DT_NEEDED
		dd	libc - _start		; @80  p_offset = 27 / needed: strtab+27 = "libc.so.6"
		dd	B + 27			; @84  p_vaddr                 (dyn: junk tag)
exitstr:	db	'exit'			; @88  p_paddr
		dd	0x100			; @92  p_filesz (low byte = NUL of "exit") (dyn: junk tag)
		dd	0x100			; @96  p_memsz
		dd	6			; @100 p_flags = R|W / DT_SYMTAB
		dd	sym - 16		; @104 p_align / symtab
						; ---- PT_DYNAMIC
		dd	2			; @108 p_type / DT_PLTRELSZ (harmless)
_start:		push	byte 42			; @112 p_offset
		jmp	short part2		; @114
		dd	B + 4			; @116 p_vaddr -> dynamic table (dyn: junk tag)
interp:		db	'/lib/ld-linux.so.2', 0	; @120 p_paddr..p_align       (dyn: junk tags)
libc:		db	'libc.so.6'		; @139 NUL + DT_NULL come from bss
 
exit_ptr	equ	B + 152
