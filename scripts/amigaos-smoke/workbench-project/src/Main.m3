UNSAFE MODULE Main;

IMPORT AmigaDOS, AmigaExec, AmigaGraphics, AmigaIntuition, AmigaWorkbench;
IMPORT RTArgs, RTIO, RTProcess, Text;

CONST
  Marker = "CM3 Workbench project v6";
  ProjectContents = "CM3 project test data\n";

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  graphicsLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;
  rastPort: AmigaGraphics.RastPort := NIL;
  programName, toolType, projectName, message: TEXT;
  projectCount: CARDINAL;
  passed := FALSE;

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

PROCEDURE CheckNoProject(index: CARDINAL): BOOLEAN =
  VAR error := -1;
      closeError: INTEGER;
      file := AmigaWorkbench.OpenProjectRead(index, error);
  BEGIN
    IF file # AmigaDOS.NoHandle THEN
      EVAL AmigaDOS.Close(file, closeError);
      RETURN FALSE;
    END;
    RETURN error = 0;
  END CheckNoProject;

PROCEDURE CloseAfterFailure(file: AmigaDOS.Handle) =
  VAR error: INTEGER;
  BEGIN
    EVAL AmigaDOS.Close(file, error);
  END CloseAfterFailure;

PROCEDURE CheckProjectFile(): TEXT =
  VAR error: INTEGER;
      file := AmigaWorkbench.OpenProjectRead(0, error);
      readback: ARRAY [0..31] OF CHAR;
      remaining := Text.Length(ProjectContents);
      position: ADDRESS := ADR(readback[0]);
      count: INTEGER;
  BEGIN
    IF file = AmigaDOS.NoHandle THEN
      RETURN "Project open failed";
    END;

    WHILE remaining > 0 DO
      count := AmigaDOS.Read(file, position, remaining, error);
      IF count <= 0 THEN
        CloseAfterFailure(file);
        RETURN "Project read failed";
      END;
      INC(position, count);
      DEC(remaining, count);
    END;

    IF NOT Text.Equal(
        Text.FromChars(SUBARRAY(readback, 0, Text.Length(ProjectContents))),
        ProjectContents) THEN
      CloseAfterFailure(file);
      RETURN "Project content differs";
    END;

    IF AmigaDOS.Read(file, ADR(readback[0]), 1, error) # 0 THEN
      CloseAfterFailure(file);
      RETURN "Project length differs";
    END;

    IF NOT AmigaDOS.Close(file, error) THEN
      RETURN "Project close failed";
    END;

    RETURN "Workbench project file passed";
  END CheckProjectFile;

BEGIN
  IF RTArgs.ArgC() # 0 THEN
    IF AmigaWorkbench.ProgramName() # NIL OR
       AmigaWorkbench.ToolType("CM3_TEST") # NIL OR
       AmigaWorkbench.ProjectCount() # 0 OR
       AmigaWorkbench.ProjectName(0) # NIL OR
       NOT CheckNoProject(0) THEN
      Fail("Shell startup guard");
    END;
    RTIO.PutText(Marker & " Shell startup control passed\n");
    RTIO.Flush();
  ELSE
    programName := AmigaWorkbench.ProgramName();
    toolType := AmigaWorkbench.ToolType("CM3_TEST");
    projectCount := AmigaWorkbench.ProjectCount();
    projectName := AmigaWorkbench.ProjectName(0);
    IF programName = NIL THEN
      message := "WBStartup program name missing";
    ELSIF NOT (Text.Equal(programName, "CM3IconTest") OR
               Text.Equal(programName, "CM3IconTest:CM3IconTest")) THEN
      message := programName;
    ELSIF toolType = NIL THEN
      message := "CM3_TEST tool type missing";
    ELSIF NOT Text.Equal(toolType, "workbench") THEN
      message := "CM3_TEST tool type differs";
    ELSIF projectCount = 0 AND projectName = NIL AND
          CheckNoProject(0) THEN
      message := "No project control passed";
      passed := TRUE;
    ELSIF projectCount # 1 THEN
      message := "Project count differs";
    ELSIF projectName = NIL THEN
      message := "Project name missing";
    ELSIF NOT Text.Equal(projectName, "CM3Project") THEN
      message := projectName;
    ELSIF AmigaWorkbench.ProjectName(1) # NIL THEN
      message := "Extra project was found";
    ELSIF NOT CheckNoProject(1) THEN
      message := "Extra project opened";
    ELSE
      message := CheckProjectFile();
      passed := Text.Equal(message, "Workbench project file passed");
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
    IF NOT passed THEN
      RTProcess.Exit(1);
    END;
  END;
END Main.
