MODULE OddRoot;

IMPORT RTIO, RTProcess, WeakRef;

TYPE Item = REF RECORD value: INTEGER END;

VAR weakItem: WeakRef.T;

PROCEDURE Initialize() =
  BEGIN
  END Initialize;

PROCEDURE Create(): REFANY =
  VAR item := NEW(Item, value := 789);
  BEGIN
    weakItem := WeakRef.FromRef(item);
    RETURN item;
  END Create;

PROCEDURE Observe(r: REFANY) =
  VAR item := WeakRef.ToRef(weakItem);
  BEGIN
    IF item = NIL OR item # r OR NARROW(item, Item).value # 789 THEN
      RTIO.PutText("CM3 Amiga odd stack root failed\n");
      RTIO.Flush();
      RTProcess.Exit(1);
    END;
    RTIO.PutText("CM3 Amiga odd stack root passed\n");
    RTIO.Flush();
  END Observe;

BEGIN
END OddRoot.
