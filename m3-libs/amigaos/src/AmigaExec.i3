UNSAFE INTERFACE AmigaExec;

TYPE Library = ADDRESS;
TYPE MemoryKind = {Any, Chip, Fast};

PROCEDURE OpenLibrary(name: TEXT; minimumVersion: INTEGER := 0): Library;
(* Returns NIL when the named library is unavailable or too old. Close every
   successful result after its last use. *)

PROCEDURE CloseLibrary(library: Library);
(* NIL is accepted and does nothing. *)

PROCEDURE CurrentTask(): ADDRESS;
(* Returns the Exec task pointer for the caller. *)

PROCEDURE SystemVersion(VAR version, revision: INTEGER);
(* Returns the running exec.library version and revision. This identifies
   Kickstart, which can differ from the Workbench disk version. *)

PROCEDURE AvailableMemory(kind: MemoryKind := MemoryKind.Any;
                          largest: BOOLEAN := FALSE): INTEGER;
(* Returns a snapshot of available bytes for the requested memory type.
   With largest set, returns the size of the largest available block. *)

END AmigaExec.
