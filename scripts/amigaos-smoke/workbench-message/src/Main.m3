UNSAFE MODULE Main;

IMPORT AmigaExec, AmigaGraphics, AmigaIntuition, AmigaWorkbench;
IMPORT RTArgs, RTIO, RTProcess, Text;

CONST Marker = "CM3 Workbench message v1";

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  graphicsLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;
  rastPort: AmigaGraphics.RastPort := NIL;
  programName, toolType, message: TEXT;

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
    RTIO.PutText(Marker & " failed at " & stage & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  IF RTArgs.ArgC() # 0 THEN
    IF AmigaWorkbench.ProgramName() # NIL OR
       AmigaWorkbench.ToolType("CM3_TEST") # NIL THEN
      Fail("Shell startup guard");
    END;
    RTIO.PutText(Marker & " Shell startup control passed\n");
    RTIO.Flush();
  ELSE
    programName := AmigaWorkbench.ProgramName();
    toolType := AmigaWorkbench.ToolType("CM3_TEST");
    IF programName = NIL THEN
      message := "WBStartup program name missing";
    ELSIF NOT Text.Equal(programName, "CM3IconTest") THEN
      message := "WBStartup program name differs";
    ELSIF toolType = NIL THEN
      message := "CM3_TEST tool type missing";
    ELSIF NOT Text.Equal(toolType, "workbench") THEN
      message := "CM3_TEST tool type differs";
    ELSIF AmigaWorkbench.ToolType("CM3_MISSING") # NIL THEN
      message := "Missing tool type was found";
    ELSE
      message := "WBStartup and tool type passed";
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
  END;
END Main.
