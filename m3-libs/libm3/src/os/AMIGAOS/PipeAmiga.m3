MODULE PipeAmiga EXPORTS Pipe;

IMPORT OSError, OSErrorAmiga;

PROCEDURE Open(VAR hr, hw: T) RAISES {OSError.E} =
  BEGIN
    OSErrorAmiga.Unsupported("Pipe.Open");
  END Open;

BEGIN
END PipeAmiga.
