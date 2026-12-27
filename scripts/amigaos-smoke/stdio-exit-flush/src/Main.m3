MODULE Main;

IMPORT Process, RTIO, RTProcess, Stdio, Thread, Wr;

CONST Marker = "CM3 libm3 exit flush v1";

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  IF Stdio.stdout = NIL THEN
    Fail("standard output");
  END;

  TRY
    Wr.PutText(Stdio.stdout, Marker & " buffered output passed\n");
  EXCEPT Wr.Failure, Thread.Alerted =>
    Fail("buffered write");
  END;

  RTIO.PutText(Marker & " calling Process.Exit\n");
  RTIO.Flush();
  Process.Exit(0);
END Main.
