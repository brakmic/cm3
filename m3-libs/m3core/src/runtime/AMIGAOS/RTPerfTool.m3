UNSAFE MODULE RTPerfTool;

PROCEDURE Start(<*UNUSED*> param: TEXT; VAR handle: Handle): BOOLEAN =
  BEGIN
    handle := -1;
    RETURN FALSE;
  END Start;

PROCEDURE Close(<*UNUSED*> handle: Handle) =
  BEGIN
  END Close;

PROCEDURE Send(<*UNUSED*> handle: Handle;
               <*UNUSED*> at: ADDRESS;
               <*UNUSED*> len: CARDINAL): BOOLEAN =
  BEGIN
    RETURN FALSE;
  END Send;

BEGIN
END RTPerfTool.
