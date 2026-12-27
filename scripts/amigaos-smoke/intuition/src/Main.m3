UNSAFE MODULE Main;

IMPORT AmigaExec, AmigaIntuition, RTIO, RTProcess;

CONST BuildMarker = "CM3 Intuition close test v1";

VAR
  library: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;

PROCEDURE Fail(stage: TEXT) =
  BEGIN
    AmigaIntuition.CloseWindow(window);
    AmigaExec.CloseLibrary(library);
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

  library := AmigaExec.OpenLibrary("intuition.library", 33);
  IF library = NIL THEN
    Fail("OpenLibrary");
  END;

  window := AmigaIntuition.OpenWindow(library, BuildMarker,
                                      64, 40, 360, 120);
  IF window = NIL THEN
    Fail("OpenWindow");
  END;

  RTIO.PutText("CM3 Intuition window opened. Click its close gadget.\n");
  RTIO.Flush();
  IF NOT AmigaIntuition.WaitForClose(window) THEN
    Fail("WaitForClose");
  END;

  AmigaIntuition.CloseWindow(window);
  window := NIL;
  AmigaExec.CloseLibrary(library);
  library := NIL;

  RTIO.PutText("CM3 Intuition close event passed\n");
  RTIO.Flush();
END Main.
