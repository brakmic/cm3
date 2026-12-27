UNSAFE INTERFACE AmigaGraphics;

IMPORT AmigaExec;

TYPE RastPort = ADDRESS;

PROCEDURE DrawText(library: AmigaExec.Library; rastPort: RastPort;
                   text: TEXT; x, y, pen: INTEGER): BOOLEAN;
(* Draws text at a baseline position with the selected foreground pen.
   Returns FALSE for missing handles or coordinates outside the native range. *)

PROCEDURE DrawLine(library: AmigaExec.Library; rastPort: RastPort;
                   x1, y1, x2, y2, pen: INTEGER): BOOLEAN;
(* Draws a line with the selected foreground pen. The caller must keep both
   the graphics library and the window that owns rastPort open. *)

END AmigaGraphics.
