MODULE Main;

IMPORT Rd, RTIO, RTProcess, Stdio, Thread, Wr;

CONST Marker = "CM3 libm3 stdin v1";

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

VAR inputCharacter: CHAR;

BEGIN
  IF Stdio.stdin = NIL OR Stdio.stdout = NIL THEN
    Fail("standard streams");
  END;

  RTIO.PutText(Marker & " type A, then press Return\n");
  RTIO.Flush();
  TRY
    inputCharacter := Rd.GetChar(Stdio.stdin);
  EXCEPT Rd.EndOfFile, Rd.Failure, Thread.Alerted =>
    Fail("input read");
  END;
  IF inputCharacter # 'A' AND inputCharacter # 'a' THEN
    Fail("expected A");
  END;

  TRY
    Wr.PutText(Stdio.stdout, Marker & " read A passed\n");
    Wr.Flush(Stdio.stdout);
  EXCEPT Wr.Failure, Thread.Alerted =>
    Fail("output write");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
