            ;;;nasm -felf64 conway.asm && gcc conway.o && ./a.out
           

         
          global  main
          global conway_run
          extern  malloc
          extern  free
          extern  puts

          %define WIDTH 255
          %define HIGHT 64
          %define LENGTH 16320;width*hight 


          section .text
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

    mov rdx, 13;
    mov rax, 1; write
    mov rdi, 1; to terminal
    lea rsi, [SanityCheck]
    syscall
    call print_newline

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

safe_print2:
  push rax
  push rcx
  push rdx
  push rdi
  push rsi
  push r8
  push r9
  push r10
  push r11

    mov rdx, 13;
    mov rax, 1; write
    mov rdi, 1; to terminal
    lea rsi, [SanityCheck2]
    syscall
    call print_newline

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
safe_print3:
  push rax
  push rcx
  push rdx
  push rdi
  push rsi
  push r8
  push r9
  push r10
  push r11

    mov rdx, 13; char to write 
    mov rax, 1; write
    mov rdi, 1; to terminal
    lea rsi, [SanityCheck3]
    syscall
    call print_newline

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

print_newline:
    mov rdx, 1; bytes to write
    mov rax, 1;write
    mov rdi, 1; to terminal
    mov rsi, nextLine
    syscall
ret
print_fill:
    mov rdx, 1;
    mov rax, 1;write
    mov rdi, 1; to terminal
    mov rsi, filler
    syscall
ret
printGrid:
 
  ;rsi is the pointer to the string

  mov r9, rsi; pointer
  mov r10, LENGTH
  mov rcx, 0; clean rcx
  mov r11, WIDTH; set new line width
  sub r11, 1; account for rcx starting at 0

    print_loop:
  cmp rcx, r10; loop check
  jge end_print
    
    
    mov rdx, 1; number of bytes to write
    mov rax, 1;write
    mov rdi, 1; to terminal
    mov rsi, r9; pointer to the string
    add rsi, rcx; shift by what has alredy been printed
    add BYTE[rsi], 0x30
    

    push r9
    push r10
    push r11
    push rcx
    push rsi

    cmp BYTE[rsi], 0x30
    je empty
    syscall; WARNING does not save registers
    ;syscall; doubles things so that image is more square
    ;syscall
    jmp not_empty
    empty:
    call print_fill
    not_empty:

    call print_fill

    pop rsi
    sub BYTE[rsi], 0x30
    pop rcx
    pop r11
    pop r10
    pop r9
    

    cmp rcx, r11
    jl newline_skip
    add r11, WIDTH
    
      push r9
      push r10
      push r11
      push rcx

    call print_newline
    
      pop rcx
      pop r11
      pop r10
      pop r9

    newline_skip:


    add rcx, 1;  
    jmp print_loop

    end_print:
    call print_newline
ret
;
;@param rdi origin_array_pointer
;@param rsi target_array_pointer
;@param rdx length of array
return_print:
    mov rcx, 0
    mov rax, 0
   
    read_array:
    cmp rcx, rdx 
    jge leave_loop
    
      mov al, BYTE[rdi+rcx]
      mov [rsi+rcx],  al
      cmp BYTE [rsi+rcx], 0
      je dead_look
      cmp BYTE [rsi+rcx], 1
      je life_look

      error_look:
      add BYTE[rsi+rcx], 0x50
      jmp end_look

      dead_look:
      add BYTE[rsi+rcx], 0x0A
      jmp end_look

      life_look:
      add BYTE[rsi+rcx], 0x3F
      jmp end_look

      end_look:
      add rcx, 1;

    jmp read_array
    leave_loop:
    
ret
fill_array:
        ;rdi is length of array
        ;rsi is location of array
        ;rdx is run extra
        call safe_print
        mov r8, 10
        mov rcx,0;

        start_fill_loop:
        cmp rcx, rdi
        jge exit_fill_loop


        mov BYTE[rsi+rcx], 0

        cmp rdx, 1;
        jne leave

        cmp r8, 3; add some live cells at the start
        jl skip9

        mov BYTE[rsi+rcx], 1
        mov r8, 0

        skip9:
        leave:

        add r8, 1
        add rcx, 1;
        jmp start_fill_loop
        exit_fill_loop:
ret
check_logic:
  ;inputs needed
   
  ; how to check -1,0,1 one for x, one for y
  ;return r8
   ;rdi,x
   ;rsi,y
   ;rdx,dx 
   ;rcx,dy

  push r12
  push r13

  mov r12, WIDTH;
  sub r12, 1
  mov r13, HIGHT
  sub r13, 1
  mov r8,0

  cmp rdx, 1
  jne next1
    cmp rdi, r12; x falling off the end of the line 
    jge end_test
    add r8, 1
    next1:

  cmp rdx, -1;
  jne next2
    cmp rdi, 0; x fallng off the begining of line 
    jle end_test
    sub r8, 1
      next2:

  cmp rcx, 1
  jne next3
    cmp rsi, r13; y fallng off the bottem
    jge end_test
      add r8, WIDTH

    next3:

  cmp rcx, -1;
  jne next4
    cmp rsi, 0; y fallng off the top
    jle end_test
      sub r8, WIDTH
      next4:
    
    
    add r8, rdi; origen, x
    imul rsi, WIDTH
    add r8, rsi; origen, y
    
    cmp r8, 0
    jnl safeCode
      ;call safe_print2
      jmp end_test
    safeCode:


    mov rax, r8
    pop r13
    pop r12
    ret

    end_test:
    mov r8, 0
    mov rax, 0

    pop r13
    pop r12
ret
populate_logic:
  ;rdi desplay mem
  ;rsi ajaency mem
  ;rdx length
          
  mov rcx, 0
  mov r9, rdx
  populate_start:
  cmp rcx, r9

  jge populate_end
    cmp BYTE[rsi+rcx], 1; lack of nebors lonely 
    jle dead
    cmp BYTE[rsi+rcx], 4; over crowding
    jge dead
    cmp BYTE[rsi+rcx], 3; if it is three flip to live
    je survive
    cmp BYTE[rdi+rcx], 1; 2 nebors contune to live
    je survive
    jmp dead 

    survive:
    mov BYTE[rdi+rcx], 1
    jmp nextLoop
    dead: ;; kill 
    
    mov BYTE[rdi+rcx], 0
    jmp nextLoop
    

    nextLoop:
    mov BYTE[rsi+rcx], 0; clean ajacenys 
    add rcx, 1
    
  jmp populate_start
  populate_end:
ret
conway_logic:
  ; rdi is pointer to the array
  ; rsi is the pointer to the array that tracks ajacencys 
  

  mov r9, LENGTH
  

  push r12
  push r13
  push r14
  push r15
  mov r15, 0

  mov r12, 0; counter
  mov r13, rdi; display 
  mov r14, rsi; ajacent 
  mov r10, 0; x 
  mov r11, 0; y

  conway_start:
  cmp r12, r9
  jge conway_end
    mov r15b, 0
      
    
    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, 1; right
    mov rcx, 1; lower 
    call check_logic
    
    cmp rax, 0
    je skip1

      cmp BYTE[r13+rax], 1
      jne skip1
      add r15b, 1

    skip1:

    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, 0; mid
    mov rcx, 1; lower 
    call check_logic
    cmp rax, 0
    je skip2
      cmp BYTE[r13+rax], 1
      jne skip2
      add r15b, 1
    skip2:
    
    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, -1; left
    mov rcx, 1; lower
    call check_logic
    cmp rax, 0
    je skip3
      cmp BYTE[r13+rax], 1
      jne skip3
      add r15b, 1
    skip3:
     
    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, 1;right
    mov rcx, 0;mid
    call check_logic
    
    cmp rax, 0
    je skip4
      
      cmp BYTE[r13+rax], 1
      jne skip4
      add r15b, 1
    skip4:
    
    
    
    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, -1;left
    mov rcx, 0;mid
    call check_logic
    cmp rax, 0
    je skip5
      cmp BYTE[r13+rax], 1
      jne skip5
      add r15b, 1

    skip5:

    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, 1; right
    mov rcx, -1; up
    call check_logic
    cmp rax, 0
    je skip6
      cmp BYTE[r13+rax], 1
      jne skip6
      add r15b, 1
    skip6:

    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, 0;mid
    mov rcx, -1;up
    call check_logic
    cmp rax, 0
    je skip7
      cmp BYTE[r13+rax], 1
      jne skip7
      add r15b, 1
    skip7:

    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, -1;left
    mov rcx, -1;up
    call check_logic
    cmp rax, 0
    je skip8
      cmp BYTE[r13+rax], 1
      jne skip8
      add r15b, 1
      skip8:

    mov rdi, r10;x
    mov rsi, r11;y
    mov rdx, 0; mid
    mov rcx, 0; mid
    call check_logic

    mov BYTE [r14+rax], r15b
    mov r15b, 0

    add r10, 1
    cmp r10, WIDTH
    jl move1
      mov r10, 0
      add r11, 1
    move1:


    add r12, 1;

    jmp conway_start
  conway_end:

  
  ;push rsi
  ;mov rsi, [store2]
  ;call printGrid ; causes segfault 
  ;pop rsi
  

  mov rdi, r13
  mov rsi, r14
  mov rdx, r9

  call populate_logic
  
  pop r15
  pop r14
  pop r13
  pop r12
ret


; @param rdi malloc pointer to array one
; @param rsi malloc pointer to array two
; @param rdx do set up
; @param rcx malloc pointer to return array
conway_run:                                       

        mov QWORD[store1], rdi
        mov QWORD[store2], rsi
        mov QWORD[store3], rcx

        ;push rdi; length of the array
        cmp rdx, 1
        jne skip_setup

        mov rdi, LENGTH
        mov rsi, [store1]
        mov rdx, 1
        call fill_array
        

        mov rdi, LENGTH
        mov rsi, [store2]
        mov rdx, 0
        call fill_array

        mov rsi, [store1]
        call printGrid
        ;mov rsi, [store2]
        ;call printGrid

        jmp end_of_set_up
        
        skip_setup:

        
        ; mov rdi, WIDTH 
        ; mov rsi, [store1]
        ; call printGrid; prints grid to consle
       
        ; mov rdi, WIDTH 
        ; mov rsi, [store2]
        ; call printGrid; prints grid to consle
       
        ;mov rax, [store2];this changes nothing
        ;push rax;this changes nothing

        ;mov rcx, 0
        ;contine_loop:
        ;  push rcx
        ;  mov rdi, WIDTH 
        ;  mov rsi, [store1]
        ;  call printGrid; prints grid to consle 
  
          mov rdi, [store1]
          mov rsi, [store2]
          call conway_logic; moves sim a step

          end_of_set_up:
          mov rdi, [store1]
          mov rsi, [store3]
          mov rdx, LENGTH
          call return_print

          ;mov rsi, [store3]
          ;call printGrid
          

         ; mov rsi, [store3]
         ; call printGrid

          ;call safe_print3
          ;pop rcx
          ;add rcx, 1
          ;cmp rcx, 3
        ;jl contine_loop


        
       
        
        
        
        
ret

;main:; This is called by the C library startup code
        mov rdi, WIDTH; width of array
        imul rdi, rdi; lenth of the array 
      
        push rdi;
        call malloc ; alocate space for array
        mov QWORD[store1], rax ; store pointer to space 
        pop rdi

        push rdi
        mov rax, 0 ; clear rax
        call malloc; alocate space for array
        mov QWORD[store2], rax ; store pointer to space
        pop rdi

        push rdi
        mov rax, 0 ; clear rax
        call malloc; alocate space for array
        mov QWORD[store3], rax ; store pointer to space
        pop rdi

        ;mov rdi, WIDTH 
        ;mov rsi, [store1]
        ;call printGrid; prints grid to consle 

        mov rdi, [store1]
        mov rsi, [store2]
        mov rdx, 0
        mov rcx, [store3]
        call conway_run

        mov rcx, 0
        contine_loop:
        push rcx

        mov rdi, [store1]
        mov rsi, [store2]
        mov rdx, 0
        mov rcx, [store3]
        call conway_run

         ; mov rdi, WIDTH 
         ; mov rsi, [store3]
          ; prints grid to consle 
          pop rcx
          add rcx, 1
          cmp rcx, 3
        jl contine_loop


        mov rdi, [store3]
        call free
        
        mov rdi, [store2]
        call free
        
        mov rdi, [store1]
        call free

        




        call safe_print
        mov rax, WIDTH
        mov rdi, 0
        add rdi, 0x30
        add rax, 0x30
        ;call exit_program
        ;skip:
        ret                            ; Return from main back into C library wrapper

            
section .data 


store1: ; cell array pointer
dq 0

store2: ; ajacency array pointer
dq 0

store3: ; output array pointer
dq 0


nextLine:
db 0x0A
filler:
db 0x20

returnValue:
db 0, 0

SanityCheck:
db "this trigered"
SanityCheck2:
db "1234567891234"
SanityCheck3:
db "/////////////"



