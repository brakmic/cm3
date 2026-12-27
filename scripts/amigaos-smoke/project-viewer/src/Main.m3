UNSAFE MODULE Main;

IMPORT AmigaDOS, AmigaExec, AmigaGraphics, AmigaIntuition, AmigaWorkbench;
IMPORT RTIO, RTProcess, Text;

CONST
  Marker = "CM3 viewer v3: press Space";
  ExpectedLine = "CM3 project test data";
  MaximumLineLength = 36;

VAR
  intuitionLibrary: AmigaExec.Library := NIL;
  graphicsLibrary: AmigaExec.Library := NIL;
  window: AmigaIntuition.Window := NIL;
  rastPort: AmigaGraphics.RastPort := NIL;
  event: AmigaIntuition.EventKind;
  projectLine: TEXT;
  projectCount: CARDINAL;
  validProject := FALSE;
  sawSpace := FALSE;
  closed := FALSE;
  code := 0;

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

PROCEDURE ReadProjectLine(VAR line: TEXT): BOOLEAN =
  VAR error := 0;
      closeError: INTEGER;
      file := AmigaWorkbench.OpenProjectRead(0, error);
      characters: ARRAY [0..MaximumLineLength - 1] OF CHAR;
      character: CHAR;
      length := 0;
      count: INTEGER;
  BEGIN
    IF file = AmigaDOS.NoHandle THEN
      line := "Project open failed";
      RETURN FALSE;
    END;

    WHILE length < NUMBER(characters) DO
      count := AmigaDOS.Read(file, ADR(character), 1, error);
      IF count < 0 THEN
        EVAL AmigaDOS.Close(file, closeError);
        line := "Project read failed";
        RETURN FALSE;
      END;
      IF count = 0 OR character = '\n' THEN
        EXIT;
      END;
      characters[length] := character;
      INC(length);
    END;

    IF NOT AmigaDOS.Close(file, error) THEN
      line := "Project close failed";
      RETURN FALSE;
    END;
    IF length = 0 THEN
      line := "Project is empty";
      RETURN FALSE;
    END;

    line := Text.FromChars(SUBARRAY(characters, 0, length));
    RETURN Text.Equal(line, ExpectedLine);
  END ReadProjectLine;

BEGIN
  projectCount := AmigaWorkbench.ProjectCount();
  IF projectCount = 1 THEN
    validProject := ReadProjectLine(projectLine);
  ELSIF projectCount = 0 THEN
    projectLine := "Open CM3Project";
  ELSE
    projectLine := "Project count differs";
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
                                projectLine, 20, 54, 1) THEN
    Fail("DrawText project");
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
  IF projectCount = 1 AND (NOT validProject OR NOT sawSpace) THEN
    Fail("project view");
  END;
  IF projectCount > 1 THEN
    Fail("project count");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
