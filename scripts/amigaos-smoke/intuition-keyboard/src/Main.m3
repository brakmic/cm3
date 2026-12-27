UNSAFE MODULE Main;

IMPORT AmigaExec, AmigaGraphics, AmigaIntuition, RTIO, RTProcess;

CONST Marker = "CM3 keyboard test v1";

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  graphicsLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;
  rastPort: AmigaGraphics.RastPort := NIL;
  event: AmigaIntuition.EventKind;
  sawSpace := FALSE;
  closed := FALSE;
  code := -1;

PROCEDURE Cleanup() =
  BEGIN
    AmigaIntuition.CloseWindow(window);
    window := NIL;
    AmigaExec.CloseLibrary(graphicsLibrary);
    graphicsLibrary := NIL;
    AmigaExec.CloseLibrary(intuitionLibrary);
    intuitionLibrary := NIL;
  END Cleanup;

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    Cleanup();
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  IF AmigaIntuition.WaitForKeyboardEvent(NIL, code) #
     AmigaIntuition.EventKind.Invalid OR code # 0 THEN
    Fail("invalid window guard");
  END;

  intuitionLibrary := AmigaExec.OpenLibrary("intuition.library", 33);
  IF intuitionLibrary = NIL THEN
    Fail("intuition.library");
  END;
  graphicsLibrary := AmigaExec.OpenLibrary("graphics.library", 33);
  IF graphicsLibrary = NIL THEN
    Fail("graphics.library");
  END;

  window := AmigaIntuition.OpenWindowWithKeyboard(
              intuitionLibrary, Marker, 64, 40, 360, 140);
  IF window = NIL THEN
    Fail("OpenWindowWithKeyboard");
  END;
  rastPort := AmigaIntuition.GetRastPort(window);
  IF rastPort = NIL THEN
    Fail("GetRastPort");
  END;
  IF NOT AmigaGraphics.DrawText(graphicsLibrary, rastPort,
                                "Click here, press Space", 20, 54, 1) THEN
    Fail("DrawText prompt");
  END;

  WHILE NOT closed DO
    event := AmigaIntuition.WaitForKeyboardEvent(window, code);
    CASE event OF
    | AmigaIntuition.EventKind.Character =>
        IF code = ORD(' ') AND NOT sawSpace THEN
          sawSpace := TRUE;
          IF NOT AmigaGraphics.DrawText(graphicsLibrary, rastPort,
                                        "Space received, now close",
                                        20, 78, 1) THEN
            Fail("DrawText response");
          END;
        END;
    | AmigaIntuition.EventKind.Close =>
        closed := TRUE;
    ELSE
      Fail("WaitForKeyboardEvent");
    END;
  END;

  Cleanup();
  IF NOT sawSpace THEN
    Fail("no Space");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
