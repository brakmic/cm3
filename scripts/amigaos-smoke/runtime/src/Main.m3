MODULE Main;

IMPORT DosFileProbe, MemoryProbeC, OddRoot, OddRootC, RTCollector, RTIO,
  RTProcess;

TYPE Item = REF RECORD value: INTEGER END;

EXCEPTION Expected;

VAR globalItem: Item;

PROCEDURE CheckGlobalHeap() =
  BEGIN
    globalItem := NEW(Item, value := 456);
    FOR index := 1 TO 10000 DO
      EVAL NEW(Item, value := index);
      IF index MOD 1000 = 0 THEN MemoryProbeC.Report(index) END;
    END;
    RTCollector.Collect();
    IF globalItem.value # 456 THEN
      RTIO.PutText("CM3 Amiga global root failed\n");
      RTIO.Flush();
      RTProcess.Exit(1);
    END;
    RTIO.PutText("CM3 Amiga global root passed\n");
    RTIO.Flush();
    globalItem := NIL;
  END CheckGlobalHeap;

PROCEDURE CheckHeap() =
  VAR item := NEW(Item, value := 123);
  BEGIN
    FOR index := 1 TO 10000 DO
      EVAL NEW(Item, value := index);
      IF index = 1000 OR index = 5000 OR index = 10000 THEN
        RTIO.PutText("CM3 Amiga local allocations progressing\n");
        RTIO.Flush();
      END;
    END;
    RTIO.PutText("CM3 Amiga local collection starting\n");
    RTIO.Flush();
    RTCollector.Collect();
    IF item.value # 123 THEN
      RTIO.PutText("CM3 Amiga local root failed\n");
      RTIO.Flush();
      RTProcess.Exit(1);
    END;
    RTIO.PutText("CM3 Amiga local root passed\n");
    RTIO.Flush();
    MemoryProbeC.Report(1);
  END CheckHeap;

BEGIN
  RTIO.PutText("CM3 Amiga runtime started\n");
  RTIO.Flush();
  MemoryProbeC.Report(0);
  CheckHeap();
  CheckGlobalHeap();
  OddRoot.Initialize();
  OddRootC.Check();
  TRY
    RAISE Expected;
  EXCEPT
    Expected => RTIO.PutText("CM3 Amiga exception passed\n");
  END;
  RTIO.PutText("CM3 Amiga allocation passed\n");
  RTIO.Flush();
  IF NOT DosFileProbe.Check() THEN
    RTIO.PutText("CM3 Amiga DOS file failed\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END;
  RTIO.PutText("CM3 Amiga DOS file passed\n");
  RTIO.Flush();
END Main.
