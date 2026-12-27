UNSAFE MODULE Main;

IMPORT AmigaDOS, File, Fmt, FS, OSError, RTIO, RTProcess, Time;

CONST ProbePath = "RAM:cm3-time-status-probe";
CONST BuildMarker = "CM3 file timestamp control v1";

VAR
  file: File.T := NIL;
  created := FALSE;
  stage: TEXT := "start";
  before, after: Time.T;
  status: File.Status;
  directory, size, days, minutes, ticks, error := 0;

PROCEDURE Cleanup() =
  BEGIN
    IF file # NIL THEN
      TRY
        file.close();
      EXCEPT OSError.E =>
      END;
      file := NIL;
    END;
    IF created THEN
      TRY
        FS.DeleteFile(ProbePath);
      EXCEPT OSError.E =>
      END;
      created := FALSE;
    END;
  END Cleanup;

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    Cleanup();
    RTIO.PutText(BuildMarker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  TRY
    stage := "read clock";
    before := Time.Now();

    stage := "create file";
    file := FS.OpenFile(ProbePath, create := FS.CreateOption.Always);
    created := TRUE;

    stage := "close file";
    file.close();
    file := NIL;

    stage := "read file status";
    status := FS.Status(ProbePath);
    IF NOT AmigaDOS.Status(ProbePath, directory, size, days, minutes,
                           ticks, error) THEN
      Fail("read raw date");
    END;

    stage := "read clock again";
    after := Time.Now();
    Cleanup();
  EXCEPT OSError.E =>
    Fail(stage);
  END;

  RTIO.PutText(BuildMarker & " clock before " & Fmt.Int(TRUNC(before)) & "\n");
  RTIO.PutText(BuildMarker & " file time " &
               Fmt.Int(TRUNC(status.modificationTime)) & "\n");
  RTIO.PutText(BuildMarker & " clock after " & Fmt.Int(TRUNC(after)) & "\n");
  RTIO.PutText(BuildMarker & " raw days " & Fmt.Int(days) &
               " minutes " & Fmt.Int(minutes) &
               " ticks " & Fmt.Int(ticks) & "\n");
  RTIO.Flush();

  IF status.modificationTime < before - 120.0D0 OR
     status.modificationTime > after + 120.0D0 THEN
    Fail("file time differs from clock");
  END;

  RTIO.PutText(BuildMarker & " passed\n");
  RTIO.Flush();
END Main.
