;; 132-byte i386 ELF that exits with exit status 42 through glibc
;; Completely vibe-coded by Claude Opus 5.5 (asked it to improve the 133-byte one)
;; Seems difficult to improve; Opus 5.5 tried three separate times and failed.

;; Derived from Brian Raiter's 297-byte original, copyright below:
;; tiny.asm: Copyright (C) 2002 Brian Raiter <breadbox@muppetlabs.com>
;; Licensed under the terms of the GNU General Public License, either
;; version 2 or (at your option) any later version.
;;
;; To build:
;;	nasm -f bin -o tiny-return-42-i386-glibc tiny-return-42-i386-glibc.asm && chmod +x tiny-return-42-i386-glibc

;; Five structures are stacked on top of each other:
;;   ELF header       @0
;;   program headers  @12  (PT_DYNAMIC @12, PT_INTERP @44 since e_phnum=3=PT_INTERP, PT_LOAD @76)
;;   dynamic table    @32  (every 8 bytes from 32 is a d_tag/d_val pair)
;;   Elf32_Sym        @8
;;   Elf32_Rel        @96
;;
;;   - code lives in e_ident; the call's disp8 doubles as st_name
;;   - r_info's symbol index is "/li", the first 3 bytes of the interp path,
;;     which pins B so that DT_SYMTAB also works as PT_LOAD's p_filesz
;;   - e_machine = EM_486 (the kernel accepts it as i386; this frees 0x20/0xD0 for st_info/st_other)
;; Dynamic tags marked "junk" are values glibc doesn't recognise, so it skips them.


BITS 32

%define B	0x0696D000

		org	   B

%define symidx	  0x696C2F		  ; = "/li"
exit_slot	 equ	B + 127			   ; JMP_SLOT writes &exit here (over "\0exi", after the lookup)

		db 0x7F, "ELF" 		; e_ident
_start:		   push	   byte 42			  ; @4
		db 0xFF, 0x57		; @6  call [edi+0x7B]  (edi = entry point, from ld.so) -> exit_slot
		dd 0x7B			  ; @8	...disp8.  Elf32_Sym.st_name: B+5 + 0x7B = B+128 = "exit"
		dd 2			   ; @12 PT_DYNAMIC					  / st_value
		dw 2, 6			  ; @16 e_type e_machine / p_offset	  / st_size
		dd dyntab			; @20 e_version / p_vaddr			/ st_info = 0x20 WEAK, st_other = 0xD0
		dd _start			; @24 e_entry	/ p_paddr
		dd 12			; @28 e_phoff	/ p_filesz
		db 'libc.so.6', 0		; @32 e_shoff e_flags e_ehsize / p_memsz p_flags p_align   dyn@32,@40: junk
		dw 32			; @42 e_phentsize
						; ---- PT_INTERP
		dd 3			   ; @44 e_phnum=3 / p_type
		dd interp - $$		 ; @48 p_offset						 dyn@48: junk (tag 101)
		dd B + 64			; @52 p_vaddr -> "\x11" (ld.so only strcmp()s it)
		dd 1			   ; @56 p_paddr  / DT_NEEDED
		dd 27			; @60 p_filesz / needed = 27 -> B+5+27 = B+32 "libc.so.6"
						;	  (kernel wants byte 101+27-1 = 127 to be NUL: it's in DT_RELENT's value)
		dd 0x11			  ; @64 p_memsz	 / DT_REL
		dd reloc			   ; @68 p_flags  / -> reloc @96
		dd 0x12			  ; @72 p_align	 / DT_RELSZ
						; ---- PT_LOAD
		dd 1			   ; @76 p_type	  / relsz = 1
		dd 5			   ; @80 p_offset / DT_STRTAB
		dd B + 5			   ; @84 p_vaddr  / strtab = B+5
		dd 6			   ; @88 p_paddr  / DT_SYMTAB
		dd B + 8 - 16*symidx	   ; @92 p_filesz = 0xD18 / symtab, so that entry "/li" lands at @8
reloc:		  dd exit_slot		 ; @96 p_memsz = B+127 (bss, ~110 MB) / Elf32_Rel.r_offset	 dyn@96: junk
		db 7			   ; @100 r_info: R_386_JMP_SLOT, sym = "/li" / p_flags = 0x696C2F07 (RWX)
interp:		   db '/lib/ld-linux.so.2', 0	; @101 ...p_align = "b/ld"			dyn@104,@112: junk
		dd 19, 8			   ; @120 DT_RELENT
		db 'exit'			; @128 dyn@128: junk tag "exit"; its NUL, d_val and the DT_NULL come from bss

dyntab		  equ	 B + 32

