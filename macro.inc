%macro sys_mmap 1
	mov rax, 9		; sys_mmap
	xor rdi, rdi            ; address zero kernel choses
	mov rsi, %1             ; length of memory map
	mov rdx, 0x03           ; PROT_READ|PROT_WRITE
	mov r10, 0x22           ; MAP_PRIVATE|MAP_ANONYMOUS
	mov r8, -1		; file discriptor -1 for none
	xor r9, r9		; offset 0
	syscall
%endmacro

%macro sys_read 3
	mov rax, 0		; sys_read
	mov rdi, %3		; file descriptor
	mov rsi, %1		; buffer to read in
	mov rdx, %2		; buffer length
	syscall
%endmacro

%macro sys_write 2
	mov rax, 1		; sys_write
	mov rdi, 1		; file descriptor
	mov rsi, %1		; buffer address
	mov rdx, %2		; buffer length
	syscall
%endmacro

%macro sys_open 1
	mov rax, 2		; sys_open
	lea rdi, [%1]           ; file path
	mov rsi, 0		; flag
	mov rdx, 0		; mode
	syscall
%endmacro

%macro sys_close 1
	mov rax, 3		; sys_close
	mov rdi, %1		; file descriptor to close
	syscall
%endmacro

%macro sys_exit 1
	mov rax, 60		; sys_exit
	mov rdi, %1		; exit code
	syscall
%endmacro

%macro NEXT 0
	inc rsi
	jmp parse
%endmacro
