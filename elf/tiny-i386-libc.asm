;; 143-byte i386 ELF that exits through libc
;; Completely vibe-coded by Claude Opus 5.5 (asked it to improve the 148-byte one)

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
;; "libc.so.6" is in the ELF header
;; DT_STRTAB's value is e_type/e_machine read as a dword (0x00030002 = B+2)
;; The reloc's r_info doubles as PT_LOAD's p_filesz.
;; Needs: no PT_GNU_STACK -> ia32 READ_IMPLIES_EXEC makes the RW segment executable,
;;        and ld.so jumping to the entry with its address in edi.

BITS 32
%define B	0x30000
		org	B
 
		db	0x7F, "ELF"		; e_ident
		dd	0x11			; @4   DT_REL
		dd	reloc			; @8   -> reloc @88
		dd	5			; @12  DT_STRTAB, value = next dword...
		dw	2, 3			; @16  ...e_type e_machine = 0x00030002 = B+2
part2:		db	0xFF, 0x57, 0x20, 0	; @20  e_version: call [edi+0x20]  (dyn: junk tag)
		dd	_start			; @24  e_entry
		dd	44			; @28  e_phoff                    (dyn: junk tag 44)
libc:		db	'libc.so.6', 0		; @32  e_shoff e_flags e_ehsize   (dyn: junk tag ".so.")
		dw	32			; @42  e_phentsize
						; ---- PT_INTERP
		dd	3			; @44  e_phnum=3 / p_type      / DT_PLTGOT (harmless)
		dd	interp - $$		; @48  p_offset
		dd	interp			; @52  p_vaddr                 (dyn: junk tag)
sym:		dd	exitstr - (B+2)		; @56  p_paddr / Elf32_Sym.st_name (sym 1; symtab = B+40)
		dd	19			; @60  p_filesz / DT_RELENT    / st_value
		dd	8			; @64  p_memsz  / relent = 8   / st_size
		dd	0x12			; @68  p_flags  / DT_RELSZ     / st_info = GLOBAL FUNC
		dd	1			; @72  p_align  / relsz = 1
						; ---- PT_LOAD
		dd	1			; @76  p_type   / DT_NEEDED
		dd	libc - (B+2)		; @80  p_offset = 30 / needed: strtab+30 = "libc.so.6"
		dd	libc - 2		; @84  p_vaddr = B+30          (dyn: junk tag)
reloc:		dd	exit_ptr		; @88  p_paddr  / Elf32_Rel.r_offset (bss slot)
		dd	0x101			; @92  p_filesz / r_info: sym 1, R_386_32 (dyn: junk tag)
		dd	0x101			; @96  p_memsz
		dd	6			; @100 p_flags = R|W / DT_SYMTAB
		dd	sym - 16		; @104 p_align / symtab
						; ---- PT_DYNAMIC
		dd	2			; @108 p_type / DT_PLTRELSZ (harmless)
_start:		push	byte 42			; @112 p_offset
		jmp	short part2		; @114
		dd	B + 4			; @116 p_vaddr -> dynamic table (dyn: junk tag)
interp:		db	'/lib/ld-linux.so.2', 0	; @120 p_paddr..p_align       (dyn: junk tags)
exitstr:	db	'exit'			; @139 NUL + DT_NULL come from bss

exit_ptr	equ	B + 144
 
