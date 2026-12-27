UNSAFE MODULE AmigaMath;

IMPORT AmigaMathC;

PROCEDURE OpenTranscendental(): Library =
  BEGIN
    RETURN AmigaMathC.OpenTranscendental();
  END OpenTranscendental;

PROCEDURE SquareRoot(
    library: Library;
    value: LONGREAL;
    VAR result: LONGREAL): BOOLEAN =
  BEGIN
    IF library = NIL THEN
      RETURN FALSE;
    END;
    RETURN AmigaMathC.SquareRoot(library, value, result) # 0;
  END SquareRoot;

PROCEDURE Sine(
    library: Library;
    value: LONGREAL;
    VAR result: LONGREAL): BOOLEAN =
  BEGIN
    IF library = NIL THEN
      RETURN FALSE;
    END;
    RETURN AmigaMathC.Sine(library, value, result) # 0;
  END Sine;

PROCEDURE CloseTranscendental(VAR library: Library) =
  BEGIN
    IF library # NIL THEN
      AmigaMathC.CloseTranscendental(library);
      library := NIL;
    END;
  END CloseTranscendental;

BEGIN
END AmigaMath.
