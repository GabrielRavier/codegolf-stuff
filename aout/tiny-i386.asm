;; Valid 22-byte a.out binary
;; One-shot vibe-coded by Claude Opus 5.5, tested on Linux 4.19 under QEMU
;; (Also Brian Raiter's original straight up doesn't work on it so ¯\(ツ)/¯)

;; Derived from Brian Raiter's 35-byte original, copyright below:
;; Copyright (C) 2000 Brian Raiter <breadbox@muppetlabs.com>
;; Licensed under the terms of the GNU General Public License, either
;; version 2 or (at your option) any later version.

;; To build:
;;	nasm -f bin -o tiny-i386 tiny-i386.asm && chmod +x tiny-i386
;;
;; (Requires a kernel with support for the a.out executable format.)

BITS 32

		org     0x1000

		dd      0x006400CC		; a_info (QMAGIC, M_386)
		dd      0x7000			; a_text
		dd      0x0F33			; a_data
		db      0			; a_bss = 0x2AB34000
_start:		inc     eax			;   "
		mov     bl, 42			;   "  / a_syms
		int     0x80			; a_syms = 0xFFFF80CD
		dw      0xFFFF			;   "
		dw      _start			; a_entry (high half, a_trsize, a_drsize = EOF zeros)

filesize	equ     $ - $$
