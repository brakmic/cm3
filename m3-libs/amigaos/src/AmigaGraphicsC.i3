<*EXTERNAL*> UNSAFE INTERFACE AmigaGraphicsC;

IMPORT Ctypes;

<*EXTERNAL "AmigaGraphicsC__DrawText"*>
PROCEDURE DrawText(library, rastPort: ADDRESS; text: Ctypes.char_star;
                   length, x, y, pen: INTEGER): INTEGER;

<*EXTERNAL "AmigaGraphicsC__DrawLine"*>
PROCEDURE DrawLine(library, rastPort: ADDRESS;
                   x1, y1, x2, y2, pen: INTEGER): INTEGER;

END AmigaGraphicsC.
