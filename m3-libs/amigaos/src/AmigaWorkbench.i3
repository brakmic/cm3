UNSAFE INTERFACE AmigaWorkbench;

IMPORT AmigaDOS;

PROCEDURE ProgramName(): TEXT;
(* Returns the launched tool name as supplied by the Workbench startup
   message. A project icon can supply a volume-qualified Default Tool path.
   Returns NIL for Shell startup or an invalid startup message. *)

PROCEDURE ToolType(name: TEXT): TEXT;
(* Reads a value from the launched tool's icon. Returns NIL for Shell startup,
   a missing icon, a missing key, or a value that does not fit the buffer. *)

PROCEDURE ProjectCount(): CARDINAL;
(* Returns the number of project icons passed with a Workbench launch.
   Returns zero for Shell startup. *)

PROCEDURE ProjectName(index: CARDINAL): TEXT;
(* Returns the project name at a zero-based index. This name is relative to
   the project's Workbench lock. Returns NIL for an invalid index or Shell
   startup. *)

PROCEDURE OpenProjectRead(index: CARDINAL; VAR error: INTEGER):
                          AmigaDOS.Handle;
(* Opens a project file relative to the lock supplied by Workbench. Returns
   NoHandle with error zero for Shell startup or an invalid index. A DOS
   failure returns NoHandle with IoErr in error. The caller closes the handle. *)

END AmigaWorkbench.
