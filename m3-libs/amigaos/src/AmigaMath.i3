UNSAFE INTERFACE AmigaMath;

TYPE Library = ADDRESS;

PROCEDURE OpenTranscendental(): Library;
(* Opens mathieeedoubtrans.library version 34 or later. Returns NIL if the
   library is unavailable. The caller must close the returned handle. *)

PROCEDURE SquareRoot(
    library: Library;
    value: LONGREAL;
    VAR result: LONGREAL): BOOLEAN;
(* Calls the system IEEE double precision square root operation. *)

PROCEDURE Sine(
    library: Library;
    value: LONGREAL;
    VAR result: LONGREAL): BOOLEAN;
(* Calls the system IEEE double precision sine operation. The input is in
   radians. *)

PROCEDURE CloseTranscendental(VAR library: Library);
(* Closes the library and sets the handle to NIL. *)

END AmigaMath.
