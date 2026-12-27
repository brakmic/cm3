UNSAFE MODULE AmigaWorkbench;

IMPORT AmigaDOS, AmigaWorkbenchC, Ctypes, M3toC, RTLinker;

CONST BufferLength = 256;

PROCEDURE IsWorkbenchLaunch(): BOOLEAN =
  BEGIN
    RETURN RTLinker.argc = 0 AND RTLinker.argv # NIL;
  END IsWorkbenchLaunch;

PROCEDURE ProgramName(): TEXT =
  VAR output: ARRAY [0..BufferLength - 1] OF Ctypes.char;
  BEGIN
    IF NOT IsWorkbenchLaunch() OR
       AmigaWorkbenchC.CopyProgramName(RTLinker.argv, ADR(output[0]),
                                       NUMBER(output)) = 0 THEN
      RETURN NIL;
    END;
    RETURN M3toC.CopyStoT(ADR(output[0]));
  END ProgramName;

PROCEDURE ToolType(name: TEXT): TEXT =
  VAR output: ARRAY [0..BufferLength - 1] OF Ctypes.char;
      cName: Ctypes.char_star;
  BEGIN
    IF NOT IsWorkbenchLaunch() OR name = NIL THEN
      RETURN NIL;
    END;
    cName := M3toC.CopyTtoS(name);
    TRY
      IF AmigaWorkbenchC.CopyToolType(RTLinker.argv, cName,
                                     ADR(output[0]), NUMBER(output)) = 0 THEN
        RETURN NIL;
      END;
      RETURN M3toC.CopyStoT(ADR(output[0]));
    FINALLY
      M3toC.FreeCopiedS(cName);
    END;
  END ToolType;

PROCEDURE ProjectCount(): CARDINAL =
  BEGIN
    IF NOT IsWorkbenchLaunch() THEN
      RETURN 0;
    END;
    RETURN AmigaWorkbenchC.ProjectCount(RTLinker.argv);
  END ProjectCount;

PROCEDURE ProjectName(index: CARDINAL): TEXT =
  VAR output: ARRAY [0..BufferLength - 1] OF Ctypes.char;
  BEGIN
    IF NOT IsWorkbenchLaunch() OR index >= ProjectCount() OR
       AmigaWorkbenchC.CopyProjectName(RTLinker.argv, index,
                                       ADR(output[0]), NUMBER(output)) = 0 THEN
      RETURN NIL;
    END;
    RETURN M3toC.CopyStoT(ADR(output[0]));
  END ProjectName;

PROCEDURE OpenProjectRead(index: CARDINAL; VAR error: INTEGER):
                          AmigaDOS.Handle =
  BEGIN
    error := 0;
    IF NOT IsWorkbenchLaunch() OR index >= ProjectCount() THEN
      RETURN AmigaDOS.NoHandle;
    END;
    RETURN AmigaWorkbenchC.OpenProjectRead(RTLinker.argv, index, error);
  END OpenProjectRead;

BEGIN
END AmigaWorkbench.
