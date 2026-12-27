UNSAFE MODULE AmigaIntuition;

IMPORT AmigaExec, AmigaIntuitionC, Ctypes, M3toC;

PROCEDURE OpenWindow(library: AmigaExec.Library; title: TEXT;
                     left, top, width, height: INTEGER): Window =
  BEGIN
    RETURN OpenNativeWindow(library, title, left, top, width, height,
                            FALSE, FALSE);
  END OpenWindow;

PROCEDURE OpenWindowWithMouseButtons(library: AmigaExec.Library; title: TEXT;
                                     left, top, width, height: INTEGER): Window =
  BEGIN
    RETURN OpenNativeWindow(library, title, left, top, width, height,
                            TRUE, FALSE);
  END OpenWindowWithMouseButtons;

PROCEDURE OpenWindowWithKeyboard(library: AmigaExec.Library; title: TEXT;
                                 left, top, width, height: INTEGER): Window =
  BEGIN
    RETURN OpenNativeWindow(library, title, left, top, width, height,
                            FALSE, TRUE);
  END OpenWindowWithKeyboard;

PROCEDURE OpenNativeWindow(library: AmigaExec.Library; title: TEXT;
                           left, top, width, height: INTEGER;
                           mouseButtons, keyboard: BOOLEAN): Window =
  VAR cTitle: Ctypes.char_star;
  BEGIN
    IF library = NIL OR title = NIL THEN
      RETURN NIL;
    END;
    cTitle := M3toC.CopyTtoS(title);
    TRY
      RETURN AmigaIntuitionC.OpenWindow(library, cTitle,
                                       left, top, width, height,
                                       ORD(mouseButtons), ORD(keyboard));
    FINALLY
      M3toC.FreeCopiedS(cTitle);
    END;
  END OpenNativeWindow;

PROCEDURE WaitForClose(window: Window): BOOLEAN =
  BEGIN
    RETURN AmigaIntuitionC.WaitForClose(window) # 0;
  END WaitForClose;

PROCEDURE WaitForEvent(window: Window; VAR x, y: INTEGER): EventKind =
  BEGIN
    CASE AmigaIntuitionC.WaitForEvent(window, x, y) OF
    | 1 => RETURN EventKind.Close;
    | 2 => RETURN EventKind.SelectDown;
    ELSE RETURN EventKind.Invalid;
    END;
  END WaitForEvent;

PROCEDURE WaitForKeyboardEvent(window: Window;
                               VAR code: INTEGER): EventKind =
  BEGIN
    CASE AmigaIntuitionC.WaitForKeyboardEvent(window, code) OF
    | 1 => RETURN EventKind.Close;
    | 3 => RETURN EventKind.Character;
    ELSE RETURN EventKind.Invalid;
    END;
  END WaitForKeyboardEvent;

PROCEDURE GetRastPort(window: Window): ADDRESS =
  BEGIN
    RETURN AmigaIntuitionC.GetRastPort(window);
  END GetRastPort;

PROCEDURE CloseWindow(window: Window) =
  BEGIN
    IF window # NIL THEN
      AmigaIntuitionC.CloseWindow(window);
    END;
  END CloseWindow;

BEGIN
END AmigaIntuition.
