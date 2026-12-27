UNSAFE MODULE DosFileProbe;

IMPORT DosFileProbeC, M3toC, Text;

CONST
  FilePath = "cm3-m3-file-probe";
  Contents = "Modula-3 on Amiga\n";

PROCEDURE Check(): BOOLEAN =
  VAR
    path := M3toC.CopyTtoS(FilePath);
    contents := M3toC.CopyTtoS(Contents);
    result: INTEGER;
  BEGIN
    TRY
      result := DosFileProbeC.Check(path, contents, Text.Length(Contents));
    FINALLY
      M3toC.FreeCopiedS(contents);
      M3toC.FreeCopiedS(path);
    END;
    RETURN result = 0;
  END Check;

BEGIN
END DosFileProbe.
