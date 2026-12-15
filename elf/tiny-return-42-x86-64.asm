;; 78-byte x86-64 ELF that exits with exit status 42
;; Completely vibe-coded by Claude Opus 5.5 (asked it to improve the 80-byte one)

;; Derived from Brian Raiter's 80-byte original, copyright below:
;; tiny.asm: Copyright (C) 2021 Brian Raiter <breadbox@muppetlabs.com>
;; Licensed under the terms of the GNU General Public License, either
;; version 2 or (at your option) any later version.
;;
;; To build:
;;	nasm -f bin -o tiny-return-42-x86-64 tiny-return-42-x86-64.asm && chmod +x tiny-return-42-x86-64

BITS 64
		org	0				; ET_DYN: kernel picks the base

		db	0x7F, "ELF"		; e_ident  (also: jg +0x45 -> offset 0x47)
		db	2, 1, 1, 0		; class/data/version/osabi (unchecked anyway)
		dd	0
phdr:		dd	1			;		p_type   = PT_LOAD
		dw	3			; e_type	p_flags  = 0x003E0003 = PF_X|PF_W
		dw	62			; e_machine
		dd	12			; e_version	p_offset = 12
		dq	0xC00000000		; e_entry	(p_offset hi, p_vaddr lo)
		dq	phdr			; e_phoff	p_vaddr  = 0xC0000000C
		dq	0x0038000000000000	; e_shoff	(p_paddr hi, p_filesz lo)
		dd	1			; e_flags	p_filesz = 0x100380000
		dw	0			; e_ehsize	p_memsz  = 0x100380000
		dw	0x38			; e_phentsize
		dw	1			; e_phnum
		dw	0			; e_shentsize
		dd	0			; e_shnum/e_shstrndx	p_align
		dd	0
		times	0x47-($-$$) db 0	; jg lands here
		mov	al, 60
		mov	dil, 42
		syscall
