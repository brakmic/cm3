UNSAFE MODULE RTOS;

IMPORT Cstdlib, RTOSAmigaC, Uuio;

PROCEDURE Exit(n: INTEGER) =
  BEGIN
    Cstdlib.exit(n);
  END Exit;

PROCEDURE Crash(<*UNUSED*> context: ADDRESS) =
  BEGIN
    Cstdlib.abort();
    LOOP END;
  END Crash;

PROCEDURE Write(a: ADDRESS; n: INTEGER) =
  BEGIN
    IF RTOSAmigaC.HasCLI() # 0 THEN
      (* Shell output redirection captures fd 1 across supported releases. *)
      EVAL Uuio.write(1, a, n);
    END;
  END Write;

BEGIN
END RTOS.
