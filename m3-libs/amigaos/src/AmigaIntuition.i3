UNSAFE INTERFACE AmigaIntuition;

IMPORT AmigaExec;

TYPE Window = ADDRESS;
TYPE EventKind = {Invalid, Close, SelectDown, Character};

PROCEDURE OpenWindow(library: AmigaExec.Library; title: TEXT;
                     left, top, width, height: INTEGER): Window;
(* Opens a window on the Workbench screen using the Kickstart 1.3 API.
   Returns NIL on failure. Keep the Intuition library open until CloseWindow. *)

PROCEDURE OpenWindowWithMouseButtons(library: AmigaExec.Library; title: TEXT;
                                     left, top, width, height: INTEGER): Window;
(* Opens a window that also receives mouse button messages. *)

PROCEDURE OpenWindowWithKeyboard(library: AmigaExec.Library; title: TEXT;
                                 left, top, width, height: INTEGER): Window;
(* Opens a window that also receives mapped single-byte characters. *)

PROCEDURE WaitForClose(window: Window): BOOLEAN;
(* Waits for the close gadget and replies to every received IDCMP message.
   Returns FALSE if window is NIL or has no message port. *)

PROCEDURE WaitForEvent(window: Window; VAR x, y: INTEGER): EventKind;
(* Waits for a close gadget or left mouse button press inside the window.
   Replies to the message before returning. Coordinates are valid for
   SelectDown only. Invalid means the window has no message port. *)

PROCEDURE WaitForKeyboardEvent(window: Window; VAR code: INTEGER): EventKind;
(* Waits for a mapped character or the close gadget. Code is valid for
   Character only. Replies to each message before returning. Invalid means
   the window has no message port. *)

PROCEDURE GetRastPort(window: Window): ADDRESS;
(* Returns the window's native drawing port. It is valid only until CloseWindow. *)

PROCEDURE CloseWindow(window: Window);
(* Closes a non-NIL window and releases its native title and handle. *)

END AmigaIntuition.
