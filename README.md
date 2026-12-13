Hello,
things to know

this is x86-64 nasm code that was run in WSL

what conway.asm does is that takes 3 pointers to Width*Height bytes of memory 
it uses the first two arrays to perform the Conway's game of life logic on the on the first given array then copies the result to the third as characters that can be printed. these characters can be determaned by changing the values added in return_print. 

width and height are defined at the top of the file along with the length which needs to be whatever Width*height is.

what Window.asm does is that it makes a window on which it prints an array of size Width*Height bytes long 
this array is the character array given by conway.asm which updates when Syscall_poll detects a change i.e. a key press. 

width and height are defined at the top of the file along with the length which needs to be whatever Width*height is. this needs to be the same as conway.asm

hello.asm is just a hello world program in assembly 

to run the code 
nasm -felf64 window.asm && nasm -felf64 conway.asm  && gcc  window.o conway.o && ./a.out
