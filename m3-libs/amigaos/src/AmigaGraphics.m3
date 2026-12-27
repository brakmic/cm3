UNSAFE MODULE AmigaGraphics;

IMPORT AmigaExec, AmigaGraphicsC, Ctypes, M3toC, Text;

PROCEDURE DrawText(library: AmigaExec.Library; rastPort: RastPort;
                   text: TEXT; x, y, pen: INTEGER): BOOLEAN =
  VAR cText: Ctypes.char_star;
  BEGIN
    IF library = NIL OR rastPort = NIL OR text = NIL THEN
      RETURN FALSE;
    END;
    cText := M3toC.CopyTtoS(text);
    TRY
      RETURN AmigaGraphicsC.DrawText(library, rastPort, cText,
                                     Text.Length(text), x, y, pen) # 0;
    FINALLY
      M3toC.FreeCopiedS(cText);
    END;
  END DrawText;

PROCEDURE DrawLine(library: AmigaExec.Library; rastPort: RastPort;
                   x1, y1, x2, y2, pen: INTEGER): BOOLEAN =
  BEGIN
    RETURN AmigaGraphicsC.DrawLine(library, rastPort,
                                   x1, y1, x2, y2, pen) # 0;
  END DrawLine;

BEGIN
END AmigaGraphics.
