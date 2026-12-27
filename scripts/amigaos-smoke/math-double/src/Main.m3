UNSAFE MODULE Main;

IMPORT AmigaMath, RTIO, RTProcess;

CONST Marker = "CM3 IEEE double math v1";

VAR
  library: AmigaMath.Library := NIL;
  result: LONGREAL := 0.0D0;

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    AmigaMath.CloseTranscendental(library);
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  RTIO.PutText(Marker & " starting\n");
  RTIO.Flush();

  library := AmigaMath.OpenTranscendental();
  IF library = NIL THEN
    Fail("OpenTranscendental");
  END;

  IF NOT AmigaMath.SquareRoot(library, 2.0D0, result) THEN
    Fail("SquareRoot call");
  END;
  IF result < 1.4142D0 OR result > 1.4143D0 THEN
    Fail("SquareRoot result");
  END;
  RTIO.PutText(Marker & " square root passed\n");

  IF NOT AmigaMath.Sine(library, 0.5D0, result) THEN
    Fail("Sine call");
  END;
  IF result < 0.4794D0 OR result > 0.4795D0 THEN
    Fail("Sine result");
  END;
  RTIO.PutText(Marker & " sine passed\n");

  AmigaMath.CloseTranscendental(library);
  IF library # NIL THEN
    Fail("CloseTranscendental");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
