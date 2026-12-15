;; Valid 22-byte a.out binary that exits with exit status 42
;; One-shot vibe-coded by Claude Opus 5.5, tested on Linux 4.19 under QEMU
;; Don't think we can get any smaller than that given a_entry can't be 0,
;; and the other magics inherently require bigger files
;; (Also Brian Raiter's original straight up doesn't work on it so ¯\(ツ)/¯)

;; Derived from Brian Raiter's 35-byte original, copyright below:
;; Copyright (C) 2000 Brian Raiter <breadbox@muppetlabs.com>
;; Licensed under the terms of the GNU General Public License, either
;; version 2 or (at your option) any later version.

;; To build:
;;	nasm -f bin -o tiny-return-42-i386 tiny-return-42-i386.asm && chmod +x tiny-return-42-i386
;;
;; (Requires a kernel with support for the a.out executable format.)

BITS 32

;; code lives in a_bss/a_syms, same idea as raiter's
;; file ends mid-a_entry, and the kernel's zero-padded read buffer supplies
;; the high half plus a_trsize/a_drsize
;; a_text + a_data + a_syms = 0x7000 + 0x0F33 + 0xFFFF80CD = 0x100000000,
;; which wraps to exactly 0 in 32 bits,
;; thus passing the "is the file big enough" check at 22 bytes,
;; with int 0x80 doubling as half of the addend

		org     0x1000

		dd      0x006400CC		; a_info (QMAGIC, M_386)
		dd      0x7000			; a_text
		dd      0x0F33			; a_data
		db      0			; a_bss = 0x2AB34000
_start:		inc     eax			;   "
		mov     bl, 42			;   "
		int     0x80			; a_syms = 0xFFFF80CD
		dw      0xFFFF			;   "
		dw      _start			; a_entry (high half, a_trsize, a_drsize = EOF zeros)

filesize	equ     $ - $$
