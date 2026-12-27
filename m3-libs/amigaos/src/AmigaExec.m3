UNSAFE MODULE AmigaExec;

IMPORT AmigaExecC, M3toC;

PROCEDURE OpenLibrary(name: TEXT; minimumVersion: INTEGER): Library =
  VAR cName := M3toC.CopyTtoS(name);
  BEGIN
    TRY
      RETURN AmigaExecC.OpenLibrary(cName, minimumVersion);
    FINALLY
      M3toC.FreeCopiedS(cName);
    END;
  END OpenLibrary;

PROCEDURE CloseLibrary(library: Library) =
  BEGIN
    IF library # NIL THEN
      AmigaExecC.CloseLibrary(library);
    END;
  END CloseLibrary;

PROCEDURE CurrentTask(): ADDRESS =
  BEGIN
    RETURN AmigaExecC.CurrentTask();
  END CurrentTask;

PROCEDURE SystemVersion(VAR version, revision: INTEGER) =
  BEGIN
    AmigaExecC.SystemVersion(version, revision);
  END SystemVersion;

PROCEDURE AvailableMemory(kind: MemoryKind; largest: BOOLEAN): INTEGER =
  BEGIN
    RETURN AmigaExecC.AvailableMemory(ORD(kind), ORD(largest));
  END AvailableMemory;

BEGIN
END AmigaExec.
