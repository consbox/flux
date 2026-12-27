;; flux -- Brainfuck Interpreter.

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

%include "macro.inc"

global start
section .text

start:
	pop rdx                ; pop argc from the stack

	cmp rdx, 1             ; jump rdx > 1
	jg read_file

	jmp exit

read_file:
	pop rdi                 ; pop argv[0] from the stack

	mov rax, 2              ; sys_open
	pop rdi			; pop argv[1] first argument (filepath)
	mov rsi, 0		; flag
	mov rdx, 0		; mode
	syscall

	test rax, rax
	js exit_error

	mov r15, rax		; save file descriptor returned by sys_open

	xor rbx, rbx		; rbx counter for number of instructions
	sub rsp, 8              ; allocate 8 bytes
count_instructions:
	sys_read rsp, 1, r15	; read one byte from file descriptor

	test rax, rax
	js exit_error

	mov r12b, [rsp]

	cmp rax, 0
	jz allocate_instruction_buffer

	cmp r12b, '>'
	je .found_instruction
	cmp r12b, '<'
	je .found_instruction
	cmp r12b, '+'
	je .found_instruction
	cmp r12b, '-'
	je .found_instruction
	cmp r12b, '.'
	je .found_instruction
	cmp r12b, ','
	je .found_instruction
	cmp r12b, '['
	je .found_instruction
	cmp r12b, ']'
	je .found_instruction

	jmp count_instructions

.found_instruction:
	inc rbx
	jmp count_instructions

allocate_instruction_buffer:
	test rbx, rbx		; nothing to run if no instructions
	jz exit

	sys_mmap rbx            ; Allocate instruction buffer
	test rax, rax
	js exit_error

	mov r14, rax		; save instruction buffer

	mov rax, 8		; sys_lseek
	mov rdi, r15		; file descriptor
	mov rsi, 0		; offeset 0
	mov rdx, 0		; SEEK_SET
	syscall

read_instruction:
	sys_read rsp, 1, r15	; read one byte from file descriptor

	test rax, rax
	js exit_error

	mov r12b, [rsp]

	cmp rax, 0
	jz close_file

	cmp r12b, '>'
	je .put_in_instruction_buffer
	cmp r12b, '<'
	je .put_in_instruction_buffer
	cmp r12b, '+'
	je .put_in_instruction_buffer
	cmp r12b, '-'
	je .put_in_instruction_buffer
	cmp r12b, '.'
	je .put_in_instruction_buffer
	cmp r12b, ','
	je .put_in_instruction_buffer
	cmp r12b, '['
	je .put_in_instruction_buffer
	cmp r12b, ']'
	je .put_in_instruction_buffer

	jmp read_instruction

.put_in_instruction_buffer:
	mov [r14], r12b		; save byte in instruction buffer
	inc r14
	jmp read_instruction

close_file:
	add rsp, 8		; clean 8 bytes from the stack

	mov rax, 3		; sys_close
	mov rdi, r15		; file descriptor to close
	syscall

allocate_tape:
	sys_mmap TAPE_SIZE
	test rax, rax
	js exit_error

	mov rdx, rax            ; pointer to tape
	sub r14, rbx		; substract size of instruction buffer
	mov rsi, r14		; pointer to instruction buffer

parse:
	mov r12b, [rsi]

	cmp r12b, '>'
	je right

	cmp r12b, '<'
	je left

	cmp r12b, '+'
	je increment

	cmp r12b, '-'
	je decrement

	cmp r12b, '.'
	je output

	cmp r12b, ','
	je input

	cmp r12b, '['
	je loop_start

	cmp r12b, ']'
	je loop_end

	cmp r12b, 0
	je exit

	NEXT
right:
	call combine
	add rdx, rcx		; increment tape by rcx
	NEXT

left:
	call combine
	sub rdx, rcx		; decrement tape by rcx
	NEXT

increment:
	call combine
	movzx rbx, byte [rdx]   ; save current cell value
	add rbx, rcx
	and rbx, 0xFF		; rbx should warp around modulo 256
	mov [rdx], bl		; move result back
	NEXT

decrement:
	call combine
	movzx rbx, byte [rdx]   ; save current cell value
	sub rbx, rcx
	and rbx, 0xFF		; rbx should warp around modulo 256
	mov [rdx], bl		; move result back
	NEXT

input:
	mov r14, rdx		; save tape pointer
	mov r15, rsi		; save instruction buffer

	sub rsp, 8		; allocate 8 bytes
	mov byte [rsp], 0       ; default to 0 for EOF

	sys_read rsp, 1, 0	; Read one byte, save on top of the stack

	test rax, rax
	js exit_error

	mov al, [rsp]		; save the byte that was read
	mov rdx, r14		; restore tape pointer

	mov [rdx], al		; store read byte in cell

	mov rsi, r15		; restore instruction buffer
	add rsp, 8		; clean 8 bytes from the stack
	NEXT

output:
	mov r14, rdx		; save tape pointer
	mov r15, rsi		; save instruction buffer

	mov rbx, rdx		; save current instruction address

	sys_write rbx, 1

	test rax, rax
	js exit_error

	mov rdx, r14		; save tape pointer
	mov rsi, r15		; save instruction buffer
	NEXT

loop_start:
	cmp byte [rdx], 0
	jz .skip_loop

	push rsi		; push return address on the stack
	NEXT

.skip_loop:
	mov r13, 1
.loop:
	inc rsi			; get next instruction

	cmp byte [rsi], '['
	je .inc_r13

	cmp byte [rsi], ']'
	je .dec_r13

	jmp .loop
.inc_r13:
	inc r13
	jmp .loop

.dec_r13:
	dec r13

	cmp r13, 0
	jnz .loop

	NEXT

loop_end:
	cmp byte [rdx], 0	; if data pointer zero finish loop
	jz .loop_finished

	mov rsi, [rsp]		; return back to [
	NEXT

.loop_finished:
	pop r13			;  pop return address
	NEXT

combine:
	xor rcx, rcx
	mov r15b, [rsi]		; copy of current instruction

.loop:
	mov r14b, [rsi]		; save current instruction

	cmp r14b, r15b
	jne .return

	inc rcx
	inc rsi

	jmp .loop

.return:
	dec rsi			; move one instruction back
	ret

exit_error:
	sys_exit 1

exit:
	sys_exit 0

section .data
	TAPE_SIZE equ 32000
section .bss
