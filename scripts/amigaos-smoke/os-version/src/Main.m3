UNSAFE MODULE Main;

IMPORT AmigaDOS, AmigaExec, Ctypes, Fmt, M3toC, OSConfig, RTArgs,
       RTIO, RTProcess, Text;

CONST Marker = "CM3 OS version v1";

PROCEDURE ReportRequested(): BOOLEAN =
  VAR count := RTArgs.ArgC();
  BEGIN
    IF count = 0 THEN RETURN FALSE END;
    FOR index := 0 TO count - 1 DO
      IF Text.Equal(RTArgs.GetArg(index), "HEADLESS-RESULT") THEN
        RETURN TRUE;
      END;
    END;
    RETURN FALSE;
  END ReportRequested;

PROCEDURE Report(message: TEXT): BOOLEAN =
  VAR
    error := 0;
    file: AmigaDOS.Handle;
    bytes: Ctypes.char_star;
    remaining: INTEGER;
    written: INTEGER;
    position: ADDRESS;
    closed: BOOLEAN;
  BEGIN
    (* Manual Shell runs keep their normal output behavior. *)
    IF NOT ReportRequested() THEN RETURN TRUE END;

    (* Direct file I/O gives the host a result even when Shell output is lost. *)
    file := AmigaDOS.OpenNew("CM3OUT:Result", error);
    IF file = AmigaDOS.NoHandle THEN RETURN FALSE END;

    bytes := M3toC.CopyTtoS(message);
    IF bytes = NIL THEN
      EVAL AmigaDOS.Close(file, error);
      RETURN FALSE;
    END;

    remaining := Text.Length(message);
    position := bytes;
    WHILE remaining > 0 DO
      written := AmigaDOS.Write(file, position, remaining, error);
      IF written <= 0 THEN EXIT END;
      INC(position, written);
      DEC(remaining, written);
    END;
    closed := AmigaDOS.Close(file, error);
    M3toC.FreeCopiedS(bytes);
    RETURN remaining = 0 AND closed;
  END Report;

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    EVAL Report("FAIL " & reason & "\n");
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

VAR version, revision: INTEGER;
    reported, expected: TEXT;

BEGIN
  AmigaExec.SystemVersion(version, revision);
  expected := Fmt.Int(version) & "." & Fmt.Int(revision);
  reported := OSConfig.OSVersion();

  IF version < 34 OR revision < 0 OR
     NOT Text.Equal(reported, expected) OR
     NOT Text.Equal(OSConfig.OSName(), "AmigaOS") OR
     NOT Text.Equal(OSConfig.HostArchitecture(), "m68k") THEN
    Fail("system information");
  END;

  IF NOT Report("PASS " & reported & "\n") THEN
    Fail("result write");
  END;
  RTIO.PutText(Marker & " Kickstart " & reported & "\n");
  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
