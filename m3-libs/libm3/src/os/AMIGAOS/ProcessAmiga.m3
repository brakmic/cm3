UNSAFE MODULE ProcessAmiga EXPORTS Process;

IMPORT AmigaDOS, AmigaExec, File, FileAmiga, OSError, OSErrorAmiga,
       Pathname, RTProcess, Word;

REVEAL T = BRANDED OBJECT
  id: ID;
END;

EXCEPTION NoChild;
<*FATAL NoChild*>

PROCEDURE Create(<*UNUSED*> cmd: Pathname.T;
                 READONLY params: ARRAY OF TEXT;
                 env: REF ARRAY OF TEXT := NIL;
                 wd: Pathname.T := NIL;
                 stdin, stdout, stderr: File.T := NIL): T
  RAISES {OSError.E} =
  BEGIN
    OSErrorAmiga.Unsupported("Process.Create");
    RETURN NIL;
  END Create;

PROCEDURE Wait(<*UNUSED*> process: T): ExitCode =
  BEGIN
    RAISE NoChild;
  END Wait;

PROCEDURE Exit(code: ExitCode := 0) =
  BEGIN
    RTProcess.Exit(code);
  END Exit;

PROCEDURE Crash(message: TEXT) =
  BEGIN
    RTProcess.Crash(NIL, message);
  END Crash;

PROCEDURE RegisterExitor(exitor: PROCEDURE()) =
  BEGIN
    RTProcess.RegisterExitor(exitor);
  END RegisterExitor;

PROCEDURE GetID(process: T): ID =
  BEGIN
    RETURN process.id;
  END GetID;

PROCEDURE GetMyID(): ID =
  BEGIN
    RETURN LOOPHOLE(AmigaExec.CurrentTask(), Word.T);
  END GetMyID;

PROCEDURE GetStandardFileHandles(VAR stdin, stdout, stderr: File.T) =
  BEGIN
    stdin := FileAmiga.NewTerminal(AmigaDOS.Input(), TRUE, FALSE);
    stdout := FileAmiga.NewTerminal(AmigaDOS.Output(), FALSE, TRUE);
    stderr := FileAmiga.NewTerminal(AmigaDOS.Output(), FALSE, TRUE);
  END GetStandardFileHandles;

PROCEDURE GetWorkingDirectory(): Pathname.T RAISES {OSError.E} =
  VAR error := 0;
      path: TEXT;
  BEGIN
    path := AmigaDOS.GetWorkingDirectory(error);
    IF path = NIL THEN
      OSErrorAmiga.Raise("GetWorkingDirectory", error);
    END;
    RETURN path;
  END GetWorkingDirectory;

PROCEDURE SetWorkingDirectory(path: Pathname.T)
  RAISES {OSError.E} =
  VAR error := 0;
  BEGIN
    IF NOT Pathname.Valid(path) THEN
      OSErrorAmiga.Raise("invalid path", 0);
    END;
    IF NOT AmigaDOS.SetWorkingDirectory(path, error) THEN
      OSErrorAmiga.Raise("SetWorkingDirectory", error);
    END;
  END SetWorkingDirectory;

BEGIN
END ProcessAmiga.
