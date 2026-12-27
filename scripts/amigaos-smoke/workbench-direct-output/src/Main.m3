UNSAFE MODULE Main;

IMPORT AmigaExec, AmigaGraphics, AmigaIntuition;
IMPORT RTArgs, RTIO, RTOS, RTProcess;

CONST Marker = "CM3 Workbench direct output v2";

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  graphicsLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;
  rastPort: AmigaGraphics.RastPort := NIL;
  fromWorkbench := FALSE;
  message: TEXT;
  outputBytes: ARRAY [0..3] OF CHAR;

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
    IF NOT fromWorkbench THEN
      RTIO.PutText(Marker & " failed at " & stage & "\n");
      RTIO.Flush();
    END;
    RTProcess.Exit(1);
  END Fail;

BEGIN
  fromWorkbench := RTArgs.ArgC() = 0;
  IF fromWorkbench THEN
    message := "Close this window to test output";
  ELSE
    message := "CM3 Shell startup control";
    RTIO.PutText(Marker & " Shell control starting\n");
    RTIO.Flush();
  END;

  intuitionLibrary := AmigaExec.OpenLibrary("intuition.library", 33);
  IF intuitionLibrary = NIL THEN
    Fail("intuition.library");
  END;
  graphicsLibrary := AmigaExec.OpenLibrary("graphics.library", 33);
  IF graphicsLibrary = NIL THEN
    Fail("graphics.library");
  END;

  window := AmigaIntuition.OpenWindow(intuitionLibrary, Marker,
                                      64, 40, 360, 140);
  IF window = NIL THEN
    Fail("OpenWindow");
  END;
  rastPort := AmigaIntuition.GetRastPort(window);
  IF rastPort = NIL THEN
    Fail("GetRastPort");
  END;
  IF NOT AmigaGraphics.DrawText(graphicsLibrary, rastPort,
                                message, 20, 54, 1) THEN
    Fail("DrawText");
  END;
  IF NOT AmigaGraphics.DrawText(graphicsLibrary, rastPort,
                                "Close this window to exit", 20, 78, 1) THEN
    Fail("DrawText");
  END;

  IF NOT AmigaIntuition.WaitForClose(window) THEN
    Fail("WaitForClose");
  END;
  Cleanup();

  outputBytes[0] := 'C';
  outputBytes[1] := 'M';
  outputBytes[2] := '3';
  outputBytes[3] := '\n';
  RTOS.Write(ADR(outputBytes[0]), NUMBER(outputBytes));
END Main.
