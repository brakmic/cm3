MODULE Main;

IMPORT Process, RTIO;

CONST Marker = "CM3 process exit status v1";

BEGIN
  RTIO.PutText(Marker & " requesting exit code 10\n");
  RTIO.Flush();
  Process.Exit(10);
END Main.
