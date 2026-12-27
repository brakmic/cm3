UNSAFE MODULE Main;

IMPORT AmigaExec, AmigaIntuition, RTIO, RTProcess;

CONST BuildMarker = "CM3 graphics open control v1";

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  graphicsLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;

PROCEDURE Cleanup() =
  BEGIN
    AmigaIntuition.CloseWindow(window);
    window := NIL;
    AmigaExec.CloseLibrary(graphicsLibrary);
    graphicsLibrary := NIL;
    AmigaExec.CloseLibrary(intuitionLibrary);
    intuitionLibrary := NIL;
  END Cleanup;

PROCEDURE Fail(stage: TEXT) =
  BEGIN
    Cleanup();
    RTIO.PutText(BuildMarker);
    RTIO.PutText(" failed at ");
    RTIO.PutText(stage);
    RTIO.PutText("\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  RTIO.PutText(BuildMarker);
  RTIO.PutText(" starting\n");
  RTIO.Flush();

  intuitionLibrary := AmigaExec.OpenLibrary("intuition.library", 33);
  IF intuitionLibrary = NIL THEN
    Fail("intuition.library");
  END;

  window := AmigaIntuition.OpenWindow(intuitionLibrary, BuildMarker,
                                      64, 40, 360, 120);
  IF window = NIL THEN
    Fail("OpenWindow");
  END;

  graphicsLibrary := AmigaExec.OpenLibrary("graphics.library", 33);
  IF graphicsLibrary = NIL THEN
    Fail("graphics.library");
  END;

  RTIO.PutText("CM3 graphics library opened. Click the close gadget.\n");
  RTIO.Flush();
  IF NOT AmigaIntuition.WaitForClose(window) THEN
    Fail("WaitForClose");
  END;

  Cleanup();
  RTIO.PutText("CM3 graphics open control passed\n");
  RTIO.Flush();
END Main.
