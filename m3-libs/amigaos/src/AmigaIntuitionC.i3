<*EXTERNAL*> UNSAFE INTERFACE AmigaIntuitionC;

IMPORT Ctypes;

<*EXTERNAL "AmigaIntuitionC__OpenWindow"*>
PROCEDURE OpenWindow(library: ADDRESS; title: Ctypes.char_star;
                     left, top, width, height, mouseButtons,
                     keyboard: INTEGER): ADDRESS;

<*EXTERNAL "AmigaIntuitionC__WaitForClose"*>
PROCEDURE WaitForClose(window: ADDRESS): INTEGER;

<*EXTERNAL "AmigaIntuitionC__WaitForEvent"*>
PROCEDURE WaitForEvent(window: ADDRESS; VAR x, y: INTEGER): INTEGER;

<*EXTERNAL "AmigaIntuitionC__WaitForKeyboardEvent"*>
PROCEDURE WaitForKeyboardEvent(window: ADDRESS; VAR code: INTEGER): INTEGER;

<*EXTERNAL "AmigaIntuitionC__GetRastPort"*>
PROCEDURE GetRastPort(window: ADDRESS): ADDRESS;

<*EXTERNAL "AmigaIntuitionC__CloseWindow"*>
PROCEDURE CloseWindow(window: ADDRESS);

END AmigaIntuitionC.
