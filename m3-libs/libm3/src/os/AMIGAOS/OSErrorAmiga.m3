MODULE OSErrorAmiga;

IMPORT Atom, AtomList, Fmt, OSError;

PROCEDURE Raise(operation: TEXT; error: INTEGER) RAISES {OSError.E} =
  BEGIN
    RAISE OSError.E(AtomList.List1(
      Atom.FromText("AmigaDOS " & operation & " error " & Fmt.Int(error))));
  END Raise;

PROCEDURE Unsupported(operation: TEXT) RAISES {OSError.E} =
  BEGIN
    RAISE OSError.E(AtomList.List1(
      Atom.FromText("AmigaOS unsupported " & operation)));
  END Unsupported;

BEGIN
END OSErrorAmiga.
