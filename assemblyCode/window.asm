
; code from https://gaultier.github.io/blog/x11_x64.html


;library libx11.so.6 

;strace ./a.out
;gedit;
;sudo yum install

;nasm -felf64 -g window.asm  && gcc  window.o  && ./a.out

%define WIDTH 255
%define HIGHT 64
%define LENGTH 16320;width*hight 


%define AF_UNIX 1
%define SOCK_STREAM 1

%define SYSCALL_READ 0
%define SYSCALL_WRITE 1
%define SYSCALL_POLL 7
%define SYSCALL_SOCKET 41
%define SYSCALL_CONNECT 42
%define SYSCALL_EXIT 60
%define SYSCALL_FCNTL 72


%define STDOUT 1

%define F_GETFL 3
%define F_SETFL 4
%define O_NONBLOCK 2048



;rdx
%define SIZEOF_SOCKADDR_UN 2+108

global main
extern conway_run
extern  malloc
extern  free

section .text



jmp exit
; Create a UNIX domain socket and connect to the X11 server.
; @returns The socket file descriptor.
connect_to_server:
    push rbp
    mov rbp, rsp

    mov rax, SYSCALL_SOCKET
    mov rdi, AF_UNIX
    mov rsi, SOCK_STREAM
    mov rdx, 0
    syscall

    cmp rax, 0
    js error

    mov rdi, rax
    sub rsp, 112 ; Store struct sockaddr_un on the stack.

  mov WORD [rsp], AF_UNIX ; Set sockaddr_un.sun_family to AF_UNIX
  ; Fill sockaddr_un.sun_path with: "/tmp/.X11-unix/X0".
  lea rsi, sun_path
  mov r12, rdi ; Save the socket file descriptor in `rdi` in `r12`.
  lea rdi, [rsp + 2]
  cld ; Move forward
  mov ecx, 19 ; Length is 19 with the null terminator.
  rep movsb ; Copy.

  ; Connect to the server: connect(2).
  mov rax, SYSCALL_CONNECT
  mov rdi, r12
  lea rsi, [rsp]
  
  mov rdx, SIZEOF_SOCKADDR_UN
  syscall

    cmp rax, 0
    js error
    mov rax, rdi; ; Return the socket fd.

    add rsp, 112

    pop rbp
    ret
; Send the handshake to the X11 server and read the returned system information.
; @param rdi The socket file descriptor
; @returns The window root id (uint32_t) in rax.
check_conection:
    push rbp
    mov rbp, rsp

  sub rsp, 1<<15
  mov BYTE [rsp + 0], 'l' ; Set order to 'l'.
  mov BYTE [rsp + 1], 0
  mov WORD [rsp + 2], 11
  mov BYTE [rsp + 4], 0
  mov BYTE [rsp + 5], 0
  mov BYTE [rsp + 6], 0
  mov BYTE [rsp + 7], 0
  mov BYTE [rsp + 8], 0
  mov BYTE [rsp + 9], 0
  mov BYTE [rsp + 10], 0
  mov BYTE [rsp + 11], 0
  mov rax, SYSCALL_WRITE
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, 12
  syscall
  cmp rax, 12 ; Check that all bytes were written.
  jnz error

  mov rax, SYSCALL_READ
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, 8
  syscall

  cmp rax, 8 ; Check that the server replied with 8 bytes.
  jnz error

  cmp BYTE [rsp], 1 ; Check that the server sent 'success' (first byte is 1).
  jnz error
  ; Read the rest of the server response: read(2).
  ; Use the stack for the read buffer.
  mov rax, SYSCALL_READ
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, 1<<15
  syscall
    
  cmp rax, 0 ; Check that the server replied with something.
  jle error

  ; Set id_base globally.
  mov edx, DWORD [rsp + 4]
  mov DWORD [id_base], edx

  ; Set id_mask globally.
  mov edx, DWORD [rsp + 8]
  mov DWORD [id_mask], edx

  ; Read the information we need, skip over the rest.
  lea rdi, [rsp] ; Pointer that will skip over some data.
  
  mov cx, WORD [rsp + 16] ; Vendor length (v).
  movzx rcx, cx

  mov al, BYTE [rsp + 21]; Number of formats (n).
  movzx rax, al ; Fill the rest of the register with zeroes to avoid garbage values.
  imul rax, 8 ; sizeof(format) == 8

  add rdi, 32 ; Skip the connection setup
  add rdi, rcx ; Skip over the vendor information (v).

  ; Skip over padding.
  add rdi, 3
  and rdi, -4

  add rdi, rax ; Skip over the format information (n*8).

  mov eax, DWORD [rdi] ; Store (and return) the window root id.

  ; Set the root_visual_id globally.
  mov edx, DWORD [rdi + 32]
  mov DWORD [root_visual_id], edx

  add rsp, 1<<15
  pop rbp
  ret

; Increment the global id.
; @return The new id.
next_id:
  push rbp
  mov rbp, rsp

  mov eax, DWORD [id] ; Load global id.

  mov edi, DWORD [id_base] ; Load global id_base.
  mov edx, DWORD [id_mask] ; Load global id_mask.

  ; Return: id_mask & (id) | id_base
  and eax, edx
  or eax, edi

  add DWORD [id], 1 ; Increment id.

  pop rbp
  ret


; Open the font on the server side.
; @param rdi The socket file descriptor.
; @param esi The font id.
open_font:
  push rbp
  mov rbp, rsp

  %define OPEN_FONT_NAME_BYTE_COUNT 5
  %define OPEN_FONT_PADDING ((4 - (OPEN_FONT_NAME_BYTE_COUNT % 4)) % 4)
  %define OPEN_FONT_PACKET_U32_COUNT (3 + (OPEN_FONT_NAME_BYTE_COUNT + OPEN_FONT_PADDING) / 4)
  %define X11_OP_REQ_OPEN_FONT 0x2d

  sub rsp, 6*8
  mov DWORD [rsp + 0*4], X11_OP_REQ_OPEN_FONT | (OPEN_FONT_NAME_BYTE_COUNT << 16)
  mov DWORD [rsp + 1*4], esi
  mov DWORD [rsp + 2*4], OPEN_FONT_NAME_BYTE_COUNT
  mov BYTE [rsp + 3*4 + 0], 'f'
  mov BYTE [rsp + 3*4 + 1], 'i'
  mov BYTE [rsp + 3*4 + 2], 'x'
  mov BYTE [rsp + 3*4 + 3], 'e'
  mov BYTE [rsp + 3*4 + 4], 'd'


  mov rax, SYSCALL_WRITE
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, OPEN_FONT_PACKET_U32_COUNT*4
  syscall

  cmp rax, OPEN_FONT_PACKET_U32_COUNT*4
  jnz error

  add rsp, 6*8

  pop rbp
  ret

; Create a X11 graphical context.
; @param rdi The socket file descriptor.
; @param esi The graphical context id.
; @param edx The window root id.
; @param ecx The font id.
create_gc:

  push rbp
  mov rbp, rsp

  sub rsp, 8*8

    %define X11_OP_REQ_CREATE_GC 0x37
    %define X11_FLAG_GC_BG 0x00000004
    %define X11_FLAG_GC_FG 0x00000008
    %define X11_FLAG_GC_FONT 0x00004000
    %define X11_FLAG_GC_EXPOSE 0x00010000

    %define CREATE_GC_FLAGS X11_FLAG_GC_BG | X11_FLAG_GC_FG | X11_FLAG_GC_FONT
    %define CREATE_GC_PACKET_FLAG_COUNT 3
    %define CREATE_GC_PACKET_U32_COUNT (4 + CREATE_GC_PACKET_FLAG_COUNT)
    %define MY_COLOR_RGB 0x0000ffff

  mov DWORD [rsp + 0*4], X11_OP_REQ_CREATE_GC | (CREATE_GC_PACKET_U32_COUNT<<16)
  mov DWORD [rsp + 1*4], esi
  mov DWORD [rsp + 2*4], edx
  mov DWORD [rsp + 3*4], CREATE_GC_FLAGS
  mov DWORD [rsp + 4*4], MY_COLOR_RGB
  mov DWORD [rsp + 5*4], 0
  mov DWORD [rsp + 6*4], ecx

  mov rax, SYSCALL_WRITE
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, CREATE_GC_PACKET_U32_COUNT*4
  syscall

  cmp rax, CREATE_GC_PACKET_U32_COUNT*4
  jnz error
  
  add rsp, 8*8

  pop rbp
  ret
; Create the X11 window.
; @param rdi The socket file descriptor.
; @param esi The new window id.
; @param edx The window root id.
; @param ecx The root visual id.
; @param r8d Packed x and y.
; @param r9d Packed w and h.
create_window:
  push rbp
  mov rbp, rsp

  %define X11_OP_REQ_CREATE_WINDOW 0x01
  %define X11_FLAG_WIN_BG_COLOR 0x00000002
  %define X11_EVENT_FLAG_KEY_RELEASE 0x0002
  %define X11_EVENT_FLAG_EXPOSURE 0x8000
  %define X11_FLAG_WIN_EVENT 0x00000800
  
  %define CREATE_WINDOW_FLAG_COUNT 2
  %define CREATE_WINDOW_PACKET_U32_COUNT (8 + CREATE_WINDOW_FLAG_COUNT)
  %define CREATE_WINDOW_BORDER 1
  %define CREATE_WINDOW_GROUP 1

  sub rsp, 12*8

  mov DWORD [rsp + 0*4], X11_OP_REQ_CREATE_WINDOW | (CREATE_WINDOW_PACKET_U32_COUNT << 16)
  mov DWORD [rsp + 1*4], esi
  mov DWORD [rsp + 2*4], edx
  mov DWORD [rsp + 3*4], r8d
  mov DWORD [rsp + 4*4], r9d
  mov DWORD [rsp + 5*4], CREATE_WINDOW_GROUP | (CREATE_WINDOW_BORDER << 16)
  mov DWORD [rsp + 6*4], ecx
  mov DWORD [rsp + 7*4], X11_FLAG_WIN_BG_COLOR | X11_FLAG_WIN_EVENT
  mov DWORD [rsp + 8*4], 0
  mov DWORD [rsp + 9*4], X11_EVENT_FLAG_KEY_RELEASE | X11_EVENT_FLAG_EXPOSURE


  mov rax, SYSCALL_WRITE
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, CREATE_WINDOW_PACKET_U32_COUNT*4
  syscall

  cmp rax, CREATE_WINDOW_PACKET_U32_COUNT*4
  jnz error

  add rsp, 12*8

  pop rbp
  ret

; Map a X11 window.
; @param rdi The socket file descriptor.
; @param esi The window id.
map_window:
    push rbp
  mov rbp, rsp

  sub rsp, 16

  %define X11_OP_REQ_MAP_WINDOW 0x08
  mov DWORD [rsp + 0*4], X11_OP_REQ_MAP_WINDOW | (2<<16)
  mov DWORD [rsp + 1*4], esi

  mov rax, SYSCALL_WRITE
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, 2*4
  syscall

  cmp rax, 2*4
  jnz error

  add rsp, 16

  pop rbp
  ret

; Set a file descriptor in non-blocking mode.
; @param rdi The file descriptor.
set_fd_non_blocking:
  push rbp
  mov rbp, rsp

  mov rax, SYSCALL_FCNTL
  mov rdi, rdi 
  mov rsi, F_GETFL
  mov rdx, 0
  syscall

  cmp rax, 0
  jl error

  ; `or` the current file status flag with O_NONBLOCK.
  mov rdx, rax
  or rdx, O_NONBLOCK

  mov rax, SYSCALL_FCNTL
  mov rdi, rdi 
  mov rsi, F_SETFL
  mov rdx, rdx
  syscall

  cmp rax, 0
  jl error

  pop rbp
  ret
; Read the X11 server reply.
; @return The message code in al.
x11_read_reply:

  push rbp
  mov rbp, rsp

  sub rsp, 64
  
  mov rax, SYSCALL_READ
  mov rdi, rdi
  lea rsi, [rsp]
  mov rdx, 64
  syscall

  cmp rax, 1
  jle error
  
  ;mov r8, 0
  ;start_loop:
  ;cmp r8, 3
  ;jge endLoop

  ;mov BYTE [OutputTest1+r8], 0
  ;mov al, BYTE [rsp+r8]
  ;mov BYTE [OutputTest1+r8], al
  ;add BYTE [OutputTest1+r8], 0x30
  

  ;cmp BYTE [rsp+r8], 61
  ;je exit
  
  ;add r8, 1
  ;jmp start_loop
  ;endLoop:

  mov al, BYTE [rsp]; reads only the first Byte of data which is the event type

  add rsp, 64

  pop rbp
  ret

; Poll indefinitely messages from the X11 server with poll(2).
; @param rdi The socket file descriptor.
; @param esi The window id.
; @param edx The gc id.
poll_messages:

  push rbp
  mov rbp, rsp

  sub rsp, 32

  %define POLLIN 0x001
  %define POLLPRI 0x002
  %define POLLOUT 0x004
  %define POLLERR  0x008
  %define POLLHUP  0x010
  %define POLLNVAL 0x020

  mov DWORD [rsp + 0*4], edi
  mov DWORD [rsp + 1*4], POLLIN

  mov DWORD [rsp + 16], esi ; window id
  mov DWORD [rsp + 20], edx ; gc id
  
  loop:
    mov rax, SYSCALL_POLL
    lea rdi, [rsp]
    mov rsi, 1
    mov rdx, -1
    syscall

    cmp rax, 0
    jle error

    cmp DWORD [rsp + 2*4], POLLERR  
    je error

    cmp DWORD [rsp + 2*4], POLLHUP  
    je error

    mov rdi, [rsp + 0*4]
    call x11_read_reply



    
    %define X11_EVENT_EXPOSURE 0xc
    cmp eax, X11_EVENT_EXPOSURE
    jnz received_other_event

    received_exposed_event:
    mov BYTE [rsp + 24], 1 ; Mark as exposed.

    received_other_event:
    cmp BYTE [rsp + 24], 1 ; exposed?
    jnz loop


   

    draw_text:
      ;call safe_print
      mov r11, 0
      
      start_text:
      cmp r11, HIGHT
      jge exit_text
      push r11
      imul r11, WIDTH
      mov r10, [pointer_to_print_array]
      lea rsi, [r10+r11]; string
      pop r11

      mov rdi, [rsp + 0*4] ; socket fd
      
      mov rdx, WIDTH ; amount to print on each line

      mov ecx, [rsp + 16] ; window id
      mov r8d, [rsp + 20] ; gc id
      mov r10, 12
      imul r10, r11
      mov r9d, 15 ; y
      add r9d, r10d
      shl r9d, 16
      or r9d, 10 ; x

      push r11
      call x11_draw_text
      pop r11

      add r11, 1
      jmp start_text
      exit_text:

    mov rdi, [pointer_to_cell_array]
    mov rsi, [pointer_to_adjacency_array]
    mov rdx, 0
    mov rcx, [pointer_to_print_array]
    call conway_run


    jmp loop

  add rsp, 32
  pop rbp
  ret



;
;
; Draw text in a X11 window with server-side text rendering.
; @param rdi The socket file descriptor.
; @param rsi The text string.
; @param edx The text string length in bytes.
; @param ecx The window id.
; @param r8d The gc id.
; @param r9d Packed x and y.
x11_draw_text:
  push rbp
  mov rbp, rsp

  sub rsp, 1024

  mov DWORD [rsp + 1*4], ecx ; Store the window id directly in the packet data on the stack.
  mov DWORD [rsp + 2*4], r8d ; Store the gc id directly in the packet data on the stack.
  mov DWORD [rsp + 3*4], r9d ; Store x, y directly in the packet data on the stack.

  mov r8d, edx ; Store the string length in r8 since edx will be overwritten next.
  mov QWORD [rsp + 1024 - 8], rdi ; Store the socket file descriptor on the stack to free the register.

  ; Compute padding and packet u32 count with division and modulo 4.
  mov eax, edx ; Put dividend in eax.
  mov ecx, 4 ; Put divisor in ecx.
  cdq ; Sign extend.
  idiv ecx ; Compute eax / ecx, and put the remainder (i.e. modulo) in edx.
  ; LLVM optimizer magic: `(4-x)%4 == -x & 3`, for some reason.
  neg edx
  and edx, 3
  mov r9d, edx ; Store padding in r9.

  mov eax, r8d 
  add eax, r9d
  shr eax, 2 ; Compute: eax /= 4
  add eax, 4 ; eax now contains the packet u32 count.


  %define X11_OP_REQ_IMAGE_TEXT8 0x4c
  mov DWORD [rsp + 0*4], r8d
  shl DWORD [rsp + 0*4], 8
  or DWORD [rsp + 0*4], X11_OP_REQ_IMAGE_TEXT8
  mov ecx, eax
  shl ecx, 16
  or [rsp + 0*4], ecx

  ; Copy the text string into the packet data on the stack.
  mov rsi, rsi ; Source string in rsi.
  lea rdi, [rsp + 4*4] ; Destination
  cld ; Move forward
  mov ecx, r8d ; String length.
  rep movsb ; Copy.

  mov rdx, rax ; packet u32 count
  imul rdx, 4
  mov rax, SYSCALL_WRITE
  mov rdi, QWORD [rsp + 1024 - 8] ; fd
  lea rsi, [rsp]
  syscall

  cmp rax, rdx
  jnz error

  add rsp, 1024
  
  pop rbp
  ret

;
;exit if called return error code
error:
    mov rax, SYSCALL_EXIT
    mov rax, 99
    syscall


main:
    call safe_print
    cmp BYTE[end_program], 0
    je run_display
      call safe_print
      call exit
    run_display:
      mov BYTE[end_program], 1

    mov rdi, LENGTH
    call malloc ; alocate space for array
    mov QWORD[pointer_to_cell_array], rax
    mov rax, 0
    mov rdi, LENGTH
    call malloc ; alocate space for array
    mov QWORD[pointer_to_adjacency_array], rax
    mov rax, 0
    mov rdi, LENGTH
    add rdi, WIDTH
    call malloc ; alocate space for array
    mov QWORD[pointer_to_print_array], rax

    mov rdi, [pointer_to_cell_array]
    mov rsi, [pointer_to_adjacency_array]
    mov rdx, 1
    mov rcx, [pointer_to_print_array]
    call conway_run




    call connect_to_server
    mov QWORD[socket_file_descriptor], rax
    mov rdi, rax;
    call check_conection
    mov DWORD[id_window_root], eax
    
    call next_id
    mov DWORD[id_gc], eax;
   
    call next_id
    mov DWORD[id_font], eax;
    
    mov esi, eax;font id
    mov rdi, [socket_file_descriptor]
    call open_font
    
    

    mov rdi, [socket_file_descriptor]
    mov esi, [id_gc]
    mov edx, [id_window_root]
    mov ecx, [id_font]
    call create_gc

    call next_id
    mov DWORD[id_new_Window], eax;

    mov rdi, [socket_file_descriptor]
    mov esi, [id_new_Window]
    mov edx, [id_window_root]
    mov ecx, [id_root_visual]
    mov r8d, 100 | (50<<16); @param r8d Packed x and y.
    mov r9d, (WIDTH<<3) | (HIGHT<<16+4); @param r9d Packed w and h.
    call create_window

    mov rdi, [socket_file_descriptor]
    mov esi, [id_new_Window]
    call map_window
    
    mov rdi, [socket_file_descriptor]
    call set_fd_non_blocking

    mov rdi, [socket_file_descriptor]
    mov esi, [id_new_Window]
    mov edx, [id_gc]
    call poll_messages



    call exit


exit:
        mov rdi, [pointer_to_adjacency_array]
        call free
        
        mov rdi, [pointer_to_cell_array]
        call free
        
        mov rdi, [pointer_to_print_array]
        call free

    mov rax, SYSCALL_EXIT
    mov rdi, 30
    syscall


safe_print:
  push rax
  push rcx
  push rdx
  push rdi
  push rsi
  push r8
  push r9
  push r10
  push r11

    mov rdx, 32;
    mov rax, 1; write
    mov rdi, 1; to terminal
    lea rsi, [SanityCheck]
    syscall
    mov rdx, 1;
    mov rax, 1; write
    mov rdi, 1; to terminal
    lea rsi, [next_line]
    syscall

  pop r11
  pop r10
  pop r9
  pop r8
  pop rsi
  pop rdi
  pop rdx
  pop rcx
  pop rax
ret



section .rodata
sun_path: db "/tmp/.X11-unix/X0", 0

section .data 
end_program:
db 0

string_Length:
dq 200

hello_world:
db "Hello_World"

pointer_to_print_array:
dq 0

pointer_to_cell_array:
dq 0

pointer_to_adjacency_array:
dq 0

loop_counter:
dd 0

next_line:
db 0x0A

SanityCheck:
db "hello_world"

OutputTest1:
db 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,0,0,0,0
OutputTest2:
dq 0, 0, 0, 0,0, 0

socket_file_descriptor: dq 0
id_font: dd 0
id_gc: dd 0
id_window_root: dd 0
id_new_Window: dd 0
id_root_visual: dd 0 ; might be id_gc but seprate for now because the name is diffrent

id: dd 0
;static id:data

id_base: dd 0
;static id_base:data

id_mask: dd 0
;static id_mask:data

root_visual_id: dd 0
;static root_visual_id:data