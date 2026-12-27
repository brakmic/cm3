UNSAFE MODULE Main;

IMPORT AmigaExec, AmigaIntuition, RTIO, RTProcess;

CONST Marker = "CM3 Intuition mouse event v1";

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;
  event: AmigaIntuition.EventKind;
  clicked := FALSE;
  closed := FALSE;
  x, y := 0;

PROCEDURE Cleanup() =
  BEGIN
    AmigaIntuition.CloseWindow(window);
    window := NIL;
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
  intuitionLibrary := AmigaExec.OpenLibrary("intuition.library", 33);
  IF intuitionLibrary = NIL THEN
    Fail("intuition.library");
  END;

  window := AmigaIntuition.OpenWindowWithMouseButtons(
              intuitionLibrary, Marker, 64, 40, 360, 170);
  IF window = NIL THEN
    Fail("OpenWindowWithMouseButtons");
  END;

  RTIO.PutText(Marker & " opened. Click inside, then close the window.\n");
  RTIO.Flush();

  WHILE NOT closed DO
    event := AmigaIntuition.WaitForEvent(window, x, y);
    CASE event OF
    | AmigaIntuition.EventKind.SelectDown =>
        IF NOT clicked THEN
          clicked := TRUE;
          RTIO.PutText(Marker & " select down at ");
          RTIO.PutInt(x);
          RTIO.PutText(" ");
          RTIO.PutInt(y);
          RTIO.PutText("\n");
          RTIO.Flush();
        END;
    | AmigaIntuition.EventKind.Close =>
        closed := TRUE;
    ELSE
      Fail("WaitForEvent");
    END;
  END;

  Cleanup();
  IF NOT clicked THEN
    Fail("no mouse click");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
