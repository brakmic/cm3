UNSAFE MODULE Main;

IMPORT AmigaExec, AmigaGraphics, AmigaIntuition, RTIO, RTProcess;

CONST BuildMarker = "CM3 graphics text test v1";

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  graphicsLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;
  rastPort: AmigaGraphics.RastPort := NIL;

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

  rastPort := AmigaIntuition.GetRastPort(window);
  IF rastPort = NIL THEN
    Fail("GetRastPort");
  END;
  IF NOT AmigaGraphics.DrawText(graphicsLibrary, rastPort,
                                "CM3 draws on AmigaOS", 20, 55, 1) THEN
    Fail("DrawText");
  END;
  IF NOT AmigaGraphics.DrawLine(graphicsLibrary, rastPort,
                                20, 70, 300, 70, 1) THEN
    Fail("DrawLine");
  END;

  RTIO.PutText("CM3 graphics calls completed. Click the close gadget.\n");
  RTIO.Flush();
  IF NOT AmigaIntuition.WaitForClose(window) THEN
    Fail("WaitForClose");
  END;

  Cleanup();
  RTIO.PutText("CM3 graphics window passed\n");
  RTIO.Flush();
END Main.
