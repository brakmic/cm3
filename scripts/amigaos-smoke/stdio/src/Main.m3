MODULE Main;

IMPORT File, Process, RTIO, RTProcess, Stdio, Thread, Wr;

CONST Marker = "CM3 libm3 stdio v1";

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

VAR
  standardInput: File.T;
  standardOutput: File.T;
  standardError: File.T;

BEGIN
  Process.GetStandardFileHandles(standardInput, standardOutput,
                                 standardError);
  IF standardInput = NIL OR standardOutput = NIL OR standardError = NIL THEN
    Fail("process handles");
  END;
  IF Stdio.stdin = NIL OR Stdio.stdout = NIL OR
     Stdio.stderr = NIL OR Stdio.bufferedStderr = NIL THEN
    Fail("Stdio streams");
  END;

  TRY
    Wr.PutText(Stdio.stdout, Marker & " stdout passed\n");
    Wr.Flush(Stdio.stdout);
    Wr.PutText(Stdio.stderr, Marker & " stderr passed\n");
    Wr.Flush(Stdio.stderr);
  EXCEPT Wr.Failure, Thread.Alerted =>
    Fail("stream write");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
