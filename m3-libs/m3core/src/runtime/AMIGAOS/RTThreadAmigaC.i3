<*EXTERNAL*> UNSAFE INTERFACE RTThreadAmigaC;

<*EXTERNAL "RTThreadAmigaC__StackUpper"*>
PROCEDURE StackUpper(): ADDRESS;
(* Return the program entry stack pointer saved by libnix. *)

<*EXTERNAL "RTThreadAmigaC__SaveRegisters"*>
PROCEDURE SaveRegisters(storage: ADDRESS);
(* Write 64 ADDRESS words to storage, including a setjmp register snapshot. *)

END RTThreadAmigaC.
