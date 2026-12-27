UNSAFE MODULE Main;

IMPORT AmigaExec, RTIO, RTProcess;

CONST Marker = "CM3 Exec memory query v1";

VAR
  anyFree, chipFree, fastFree: INTEGER;
  chipLargest, fastLargest: INTEGER;

PROCEDURE PrintValue(label: TEXT; value: INTEGER) =
  BEGIN
    RTIO.PutText(Marker & " " & label & " ");
    RTIO.PutInt(value);
    RTIO.PutText("\n");
  END PrintValue;

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    RTIO.PutText(Marker & " failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  anyFree := AmigaExec.AvailableMemory();
  chipFree := AmigaExec.AvailableMemory(AmigaExec.MemoryKind.Chip);
  fastFree := AmigaExec.AvailableMemory(AmigaExec.MemoryKind.Fast);
  chipLargest := AmigaExec.AvailableMemory(AmigaExec.MemoryKind.Chip, TRUE);
  fastLargest := AmigaExec.AvailableMemory(AmigaExec.MemoryKind.Fast, TRUE);

  PrintValue("any free", anyFree);
  PrintValue("chip free", chipFree);
  PrintValue("fast free", fastFree);
  PrintValue("chip largest", chipLargest);
  PrintValue("fast largest", fastLargest);
  RTIO.Flush();

  IF anyFree <= 0 OR chipFree <= 0 OR fastFree <= 0 OR
     chipLargest <= 0 OR fastLargest <= 0 THEN
    Fail("available bytes");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
