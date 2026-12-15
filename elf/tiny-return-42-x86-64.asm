;; 73-byte x86-64 ELF that exits with exit status 42

;; Beaten to the punch by at least 3 years, by lm978: https://tmpout.sh/3/22.html
;; Basically the same method, but this program does it slightly differently
;; (Perhaps independently discovered; idk how much tmpout.sh was in Opus 5.5's training data)

;; Completely vibe-coded by Claude Opus 5.5 (asked it to improve the 78-byte one)
;; Opus 5.5 thinks it's the smallest one possible.
;; It also independently tried to improve it twice and failed.

;; Claude's reasoning as to why it can't go smaller:
;; 1. Phdr placement.
;;    load_elf_phdrs reads the whole program header table and fails with -EIO on a short read.
;;    So the file size is at least e_phoff + 56.
;;    The question is where a 56-byte phdr can overlap the ehdr:
;; p ≤ 9: the forced bytes 03 00 3E 00 (e_type/e_machine) land in the upper bytes of p_offset.
;;        That puts p_offset ≥ 4096, so the mapping starts past EOF.
;; p = 10: p_offset is forced to 0x3E.
;;         The only small entry solution needs vaddr to have a page offset of 10,
;;         but it has to be 0x3E. Dead.
;; p = 11: the entry equation is k = V·(2²⁴−1) − 11·2⁴⁰ + off.
;;         Its smallest solution is about 16M. Dead.
;; p = 13–19: p_type (which must be 01 00 00 00) overlaps e_type/e_machine. Dead.
;; p = 20–23: the value of e_phoff lands in the upper bytes of p_offset,
;;            which pushes it past 4096. Dead.
;; p = 24: works, but needs at least 80 bytes.
;; So p = 12 is the only layout under 80 bytes, which gives a lower bound of 68.
;; 2. At p = 12 the entry is forced to file offset 0.
;;    e_entry's low dword is the high half of p_offset, so it must be 0.
;;    Its high dword L is the low half of p_vaddr.
;;    vaddr has to match p_offset mod 4096, and the load bias cancels out mod 2⁶⁴.
;;    Together that gives an entry at file offset k = (L−12)(2³²−1) + off − 12.
;;    The only small solution is L = 12, off = 12, k = 0.
;; 3. Offset 0 is 7F 45 = jg +0x45. At exec, RFLAGS is just IF, so the jump is always taken.
;;    You always land at 0x47, and that byte has to exist and be real code.
;; 4. 72 doesn't work. With one byte at 0x47, everything after it is the zero tail of the page.
;;    00 00 is add [rax], al with rax = 0.
;;    No single-byte opcode followed by zeros gets you back to offset 4:
;;    ret pops argc, and every jump or call form gets a displacement of 0.
;;    So you need 0x47 + 2 = 73. The three bytes at 0x44–0x46 are dead, and that can't be fixed.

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
code:		mov	al, 60			; EI_CLASS..EI_PAD: never checked, so
		push	42			;	the whole program lives here
		pop	rdi
		syscall
		db	0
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
		times	0x47-($-$$) db 0	; jg lands here...
		jmp	short code		; ...and bounces straight back
