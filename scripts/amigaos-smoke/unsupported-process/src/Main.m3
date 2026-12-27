MODULE Main;

IMPORT Atom, OSError, Pipe, Process, RTIO, RTProcess, Text;

CONST Marker = "CM3 unsupported process v1";

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

PROCEDURE IsUnsupported(code: OSError.Code; operation: TEXT): BOOLEAN =
  BEGIN
    RETURN code # NIL AND code.tail = NIL AND
      Text.Equal(Atom.ToText(code.head),
                 "AmigaOS unsupported " & operation);
  END IsUnsupported;

PROCEDURE CheckCreate() =
  VAR rejected := FALSE;
  BEGIN
    TRY
      EVAL Process.Create("CM3NoChild", ARRAY OF TEXT{});
    EXCEPT OSError.E(code) =>
      rejected := IsUnsupported(code, "Process.Create");
    END;
    IF NOT rejected THEN Fail("Process.Create") END;
    RTIO.PutText(Marker & " Process.Create passed\n");
    RTIO.Flush();
  END CheckCreate;

PROCEDURE CheckPipe() =
  VAR reader, writer: Pipe.T;
      rejected := FALSE;
  BEGIN
    TRY
      Pipe.Open(reader, writer);
    EXCEPT OSError.E(code) =>
      rejected := IsUnsupported(code, "Pipe.Open");
    END;
    IF NOT rejected THEN Fail("Pipe.Open") END;
    RTIO.PutText(Marker & " Pipe.Open passed\n");
    RTIO.Flush();
  END CheckPipe;

BEGIN
  CheckCreate();
  CheckPipe();
  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
