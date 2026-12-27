UNSAFE MODULE RTArgs;

IMPORT Ctypes, M3toC, RTLinker;

VAR environmentCount: CARDINAL := 0;

PROCEDURE ArgC(): CARDINAL =
  BEGIN
    RETURN RTLinker.argc;
  END ArgC;

PROCEDURE GetArg(n: CARDINAL): TEXT =
  VAR value: Ctypes.char_star_star := RTLinker.argv + n * ADRSIZE(ADDRESS);
  BEGIN
    <*ASSERT n < RTLinker.argc*>
    RETURN M3toC.StoT(value^);
  END GetArg;

PROCEDURE EnvC(): CARDINAL =
  VAR values: Ctypes.char_star_star := RTLinker.envp;
  BEGIN
    IF values = NIL THEN RETURN 0 END;
    IF environmentCount = 0 THEN
      WHILE values^ # NIL DO
        INC(values, ADRSIZE(ADDRESS));
        INC(environmentCount);
      END;
    END;
    RETURN environmentCount;
  END EnvC;

PROCEDURE GetEnv(n: CARDINAL): TEXT =
  VAR value: Ctypes.char_star_star := RTLinker.envp + n * ADRSIZE(ADDRESS);
  BEGIN
    <*ASSERT n < EnvC()*>
    RETURN M3toC.StoT(value^);
  END GetEnv;

BEGIN
END RTArgs.
