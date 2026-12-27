UNSAFE MODULE Main;

IMPORT AmigaDOS, AmigaExec, M3toC, RTIO, RTProcess, Text;

CONST
  FilePath = "cm3-native-api-probe";
  Contents = "CM3 native AmigaDOS API\n";

VAR
  file := AmigaDOS.NoHandle;
  created := FALSE;
  error := 0;
  cleanupError := 0;
  readback: ARRAY [0..63] OF CHAR;

PROCEDURE Fail(stage: TEXT) =
  BEGIN
    IF file # AmigaDOS.NoHandle THEN
      EVAL AmigaDOS.Close(file, cleanupError);
      file := AmigaDOS.NoHandle;
    END;
    IF created THEN
      EVAL AmigaDOS.DeleteFile(FilePath, cleanupError);
    END;
    RTIO.PutText("CM3 native Amiga API failed at ");
    RTIO.PutText(stage);
    RTIO.PutText(" IoErr=");
    RTIO.PutInt(error);
    RTIO.PutText("\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

PROCEDURE CheckLibrary() =
  VAR library := AmigaExec.OpenLibrary("intuition.library", 33);
      missing: AmigaExec.Library;
  BEGIN
    IF library = NIL THEN
      Fail("OpenLibrary");
    END;
    AmigaExec.CloseLibrary(library);
    missing := AmigaExec.OpenLibrary("cm3-missing.library");
    IF missing # NIL THEN
      AmigaExec.CloseLibrary(missing);
      Fail("missing library");
    END;
    RTIO.PutText("CM3 native Exec library passed\n");
    RTIO.Flush();
  END CheckLibrary;

PROCEDURE CheckFile() =
  VAR
    bytes := M3toC.CopyTtoS(Contents);
    count: INTEGER;
    remaining: INTEGER;
    position: ADDRESS;
  BEGIN
    TRY
      file := AmigaDOS.OpenRead(FilePath, error);
      IF file # AmigaDOS.NoHandle THEN
        created := FALSE;
        Fail("existing test file");
      END;
      IF error = 0 THEN
        Fail("missing file error");
      END;

      file := AmigaDOS.OpenNew(FilePath, error);
      IF file = AmigaDOS.NoHandle THEN
        Fail("OpenNew");
      END;
      created := TRUE;

      remaining := Text.Length(Contents);
      position := bytes;
      WHILE remaining > 0 DO
        count := AmigaDOS.Write(file, position, remaining, error);
        IF count <= 0 THEN
          Fail("Write");
        END;
        INC(position, count);
        DEC(remaining, count);
      END;
      IF NOT AmigaDOS.Close(file, error) THEN
        file := AmigaDOS.NoHandle;
        Fail("close after write");
      END;
      file := AmigaDOS.NoHandle;

      file := AmigaDOS.OpenRead(FilePath, error);
      IF file = AmigaDOS.NoHandle THEN
        Fail("reopen");
      END;

      remaining := Text.Length(Contents);
      position := ADR(readback[0]);
      WHILE remaining > 0 DO
        count := AmigaDOS.Read(file, position, remaining, error);
        IF count <= 0 THEN
          Fail("Read");
        END;
        INC(position, count);
        DEC(remaining, count);
      END;
      FOR index := 0 TO Text.Length(Contents) - 1 DO
        IF readback[index] # Text.GetChar(Contents, index) THEN
          Fail("readback");
        END;
      END;
      IF AmigaDOS.Seek(file, 0, AmigaDOS.Origin.Current, error) #
         Text.Length(Contents) THEN
        Fail("seek current");
      END;
      IF AmigaDOS.Seek(file, 0, AmigaDOS.Origin.Beginning, error) # 0 THEN
        Fail("seek beginning");
      END;
      IF AmigaDOS.Read(file, ADR(readback[0]), 1, error) # 1 OR
         readback[0] # Text.GetChar(Contents, 0) THEN
        Fail("read after seek");
      END;
      IF AmigaDOS.Seek(file, 0, AmigaDOS.Origin.End, error) #
         Text.Length(Contents) THEN
        Fail("seek end");
      END;
      IF AmigaDOS.Read(file, ADR(readback[0]), 1, error) # 0 THEN
        Fail("end of file");
      END;
      IF AmigaDOS.Seek(file, Text.Length(Contents) + 1,
                       AmigaDOS.Origin.Beginning, error) # -1 OR
         error = 0 THEN
        Fail("seek beyond end");
      END;
      IF NOT AmigaDOS.Close(file, error) THEN
        file := AmigaDOS.NoHandle;
        Fail("close after read");
      END;
      file := AmigaDOS.NoHandle;

      IF NOT AmigaDOS.DeleteFile(FilePath, error) THEN
        Fail("DeleteFile");
      END;
      created := FALSE;
      file := AmigaDOS.OpenRead(FilePath, error);
      IF file # AmigaDOS.NoHandle OR error = 0 THEN
        Fail("deleted file still present");
      END;
      RTIO.PutText("CM3 native AmigaDOS file passed\n");
      RTIO.Flush();
    FINALLY
      M3toC.FreeCopiedS(bytes);
    END;
  END CheckFile;

BEGIN
  CheckLibrary();
  CheckFile();
END Main.
