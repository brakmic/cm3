MODULE PathnameAmiga EXPORTS Pathname;

IMPORT Text;

CONST MaximumNativeLength = 255;

PROCEDURE Valid(pn: T): BOOLEAN =
  VAR
    colonSeen := FALSE;
    slashSeen := FALSE;
    index := 0;
  BEGIN
    IF pn = NIL OR Text.Length(pn) > MaximumNativeLength THEN
      RETURN FALSE;
    END;

    WHILE index < Text.Length(pn) DO
      WITH character = Text.GetChar(pn, index) DO
        IF character = '\000' THEN
          RETURN FALSE;
        ELSIF character = ':' THEN
          IF colonSeen OR slashSeen THEN
            RETURN FALSE;
          END;
          colonSeen := TRUE;
        ELSIF character = '/' THEN
          slashSeen := TRUE;
        END;
      END;
      INC(index);
    END;
    RETURN TRUE;
  END Valid;

PROCEDURE RootEnd(pn: T): INTEGER =
  VAR index := 0;
  BEGIN
    WHILE index < Text.Length(pn) DO
      IF Text.GetChar(pn, index) = ':' THEN
        RETURN index;
      END;
      INC(index);
    END;
    RETURN -1;
  END RootEnd;

PROCEDURE Decompose(pn: T): Arcs RAISES {Invalid} =
  VAR
    arcs := NEW(Arcs).init();
    rootEnd: INTEGER;
    first: INTEGER;
    length: INTEGER;
    index: INTEGER;
  BEGIN
    IF NOT Valid(pn) THEN
      RAISE Invalid;
    END;

    rootEnd := RootEnd(pn);
    IF rootEnd >= 0 THEN
      arcs.addhi(Text.Sub(pn, 0, rootEnd + 1));
    ELSE
      arcs.addhi(NIL);
    END;

    first := rootEnd + 1;
    length := Text.Length(pn);
    index := first;
    WHILE index < length DO
      IF Text.GetChar(pn, index) = '/' THEN
        IF index = first THEN
          arcs.addhi(Parent);
        ELSE
          arcs.addhi(Text.Sub(pn, first, index - first));
        END;
        first := index + 1;
      END;
      INC(index);
    END;
    IF first < length THEN
      arcs.addhi(Text.Sub(pn, first, length - first));
    ELSIF length > 1 AND Text.GetChar(pn, length - 1) = '/' AND
          Text.GetChar(pn, length - 2) # '/' THEN
      arcs.addhi(Current);
    END;
    RETURN arcs;
  END Decompose;

PROCEDURE Compose(arcs: Arcs): T RAISES {Invalid} =
  VAR
    result: TEXT;
    root: TEXT;
    arc: TEXT;
    last: CHAR;
    characterIndex: INTEGER;
  BEGIN
    IF arcs = NIL OR arcs.size() = 0 THEN
      RAISE Invalid;
    END;

    root := arcs.getlo();
    IF root = NIL THEN
      result := "";
    ELSIF Text.Length(root) > 0 AND
          Text.GetChar(root, Text.Length(root) - 1) = ':' AND Valid(root) THEN
      result := root;
    ELSE
      RAISE Invalid;
    END;

    FOR index := 1 TO arcs.size() - 1 DO
      arc := arcs.get(index);
      IF arc = NIL THEN
        RAISE Invalid;
      END;
      IF Text.Equal(arc, Parent) THEN
        IF Text.Length(result) > 0 THEN
          last := Text.GetChar(result, Text.Length(result) - 1);
          IF last # ':' AND last # '/' THEN
            result := result & "/";
          END;
        END;
        result := result & "/";
      ELSE
        characterIndex := 0;
        WHILE characterIndex < Text.Length(arc) DO
          WITH character = Text.GetChar(arc, characterIndex) DO
            IF character = ':' OR character = '/' OR character = '\000' THEN
              RAISE Invalid;
            END;
          END;
          INC(characterIndex);
        END;
        IF Text.Length(result) > 0 THEN
          last := Text.GetChar(result, Text.Length(result) - 1);
          IF last # ':' AND last # '/' THEN
            result := result & "/";
          END;
        END;
        result := result & arc;
      END;
    END;
    IF NOT Valid(result) THEN
      RAISE Invalid;
    END;
    RETURN result;
  END Compose;

PROCEDURE Absolute(pn: T): BOOLEAN =
  BEGIN
    RETURN pn # NIL AND RootEnd(pn) >= 0;
  END Absolute;

PROCEDURE LastStart(pn: T): INTEGER =
  VAR
    start := 0;
    index := 0;
  BEGIN
    WHILE index < Text.Length(pn) DO
      WITH character = Text.GetChar(pn, index) DO
        IF character = ':' OR character = '/' THEN
          start := index + 1;
        END;
      END;
      INC(index);
    END;
    RETURN start;
  END LastStart;

PROCEDURE Prefix(pn: T): T =
  VAR start := LastStart(pn);
  BEGIN
    IF start = 0 THEN
      RETURN "";
    END;
    IF Text.GetChar(pn, start - 1) = ':' THEN
      RETURN Text.Sub(pn, 0, start);
    END;
    IF start = 1 THEN
      RETURN "/";
    END;
    RETURN Text.Sub(pn, 0, start - 1);
  END Prefix;

PROCEDURE Last(pn: T): T =
  VAR start := LastStart(pn);
  BEGIN
    RETURN Text.Sub(pn, start, Text.Length(pn) - start);
  END Last;

PROCEDURE ExtensionStart(pn: T): INTEGER =
  VAR
    start := LastStart(pn);
    extension := Text.Length(pn);
    index := start;
  BEGIN
    WHILE index < Text.Length(pn) DO
      IF Text.GetChar(pn, index) = '.' THEN
        extension := index;
      END;
      INC(index);
    END;
    RETURN extension;
  END ExtensionStart;

PROCEDURE Base(pn: T): T =
  BEGIN
    RETURN Text.Sub(pn, 0, ExtensionStart(pn));
  END Base;

EXCEPTION InvalidJoin;
<*FATAL InvalidJoin*>

PROCEDURE Join(pn, base: T; ext: TEXT): T =
  VAR result := base;
  BEGIN
    IF pn # NIL AND Text.Length(pn) > 0 THEN
      IF Absolute(base) THEN
        RAISE InvalidJoin;
      END;
      result := pn;
      IF Text.Length(base) > 0 THEN
        WITH last = Text.GetChar(pn, Text.Length(pn) - 1) DO
          IF last # ':' AND last # '/' THEN
            result := result & "/";
          END;
        END;
        result := result & base;
      END;
    END;
    IF ext # NIL THEN
      result := result & "." & ext;
    END;
    RETURN result;
  END Join;

PROCEDURE LastBase(pn: T): T =
  VAR
    start := LastStart(pn);
    extension := ExtensionStart(pn);
  BEGIN
    RETURN Text.Sub(pn, start, extension - start);
  END LastBase;

PROCEDURE LastExt(pn: T): TEXT =
  VAR extension := ExtensionStart(pn);
  BEGIN
    IF extension = Text.Length(pn) THEN
      RETURN "";
    END;
    RETURN Text.Sub(pn, extension + 1, Text.Length(pn) - extension - 1);
  END LastExt;

PROCEDURE ReplaceExt(pn: T; ext: TEXT): T =
  BEGIN
    IF LastStart(pn) = Text.Length(pn) THEN
      RETURN pn;
    END;
    RETURN Base(pn) & "." & ext;
  END ReplaceExt;

BEGIN
  Parent := "/";
  Current := "";
END PathnameAmiga.
