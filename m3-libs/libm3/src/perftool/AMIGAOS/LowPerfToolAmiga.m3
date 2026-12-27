MODULE LowPerfToolAmiga EXPORTS LowPerfTool;

IMPORT File;

PROCEDURE Start(<*UNUSED*> name: TEXT; VAR r, w: File.T): BOOLEAN =
  BEGIN
    r := NIL;
    w := NIL;
    RETURN FALSE;
  END Start;

PROCEDURE StartAndWait(name: TEXT; VAR r, w: File.T): BOOLEAN =
  BEGIN
    RETURN Start(name, r, w);
  END StartAndWait;

PROCEDURE ParamStart(param: TEXT; VAR r, w: File.T): BOOLEAN =
  BEGIN
    RETURN Start(param, r, w);
  END ParamStart;

PROCEDURE ParamStartAndWait(param: TEXT; VAR r, w: File.T): BOOLEAN =
  BEGIN
    RETURN Start(param, r, w);
  END ParamStartAndWait;

BEGIN
END LowPerfToolAmiga.
