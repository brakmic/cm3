UNSAFE MODULE FileAmiga;

IMPORT AmigaDOS, File, FS, OSError, OSErrorAmiga, Pathname,
       Pipe, RegularFile, Terminal;

EXCEPTION BadHandle;
<*FATAL BadHandle*>

REVEAL
  File.T = T BRANDED OBJECT OVERRIDES
    read := FileRead;
    write := FileWrite;
    status := FileStatus;
    close := FileClose;
  END;

  RegularFile.T = RegularFile.Public BRANDED OBJECT OVERRIDES
    seek := RegularFileSeek;
    flush := RegularFileFlush;
    lock := RegularFileLock;
    unlock := RegularFileUnlock;
  END;

  Terminal.T = File.T BRANDED OBJECT END;
  Pipe.T = File.T BRANDED OBJECT END;

PROCEDURE NewRegular(handle: AmigaDOS.Handle; path: Pathname.T;
                     readable, writable: BOOLEAN): File.T =
  BEGIN
    RETURN NEW(RegularFile.T, handle := handle, path := path,
               readable := readable, writable := writable, owned := TRUE);
  END NewRegular;

PROCEDURE NewTerminal(handle: AmigaDOS.Handle;
                      readable, writable: BOOLEAN): File.T =
  BEGIN
    IF handle = AmigaDOS.NoHandle THEN
      RETURN NIL;
    END;
    RETURN NEW(Terminal.T, handle := handle, readable := readable,
               writable := writable, owned := FALSE);
  END NewTerminal;

PROCEDURE CheckOpen(file: File.T) =
  BEGIN
    IF file.closed OR file.handle = AmigaDOS.NoHandle THEN
      RAISE BadHandle;
    END;
  END CheckOpen;

PROCEDURE FileRead(file: File.T; VAR bytes: ARRAY OF File.Byte;
                   mayBlock: BOOLEAN := TRUE): INTEGER RAISES {OSError.E} =
  VAR error := 0;
      count: INTEGER;
  BEGIN
    CheckOpen(file);
    IF NOT file.readable OR NUMBER(bytes) = 0 THEN
      RAISE BadHandle;
    END;
    IF NOT mayBlock AND ISTYPE(file, Terminal.T) THEN
      OSErrorAmiga.Unsupported("nonblocking terminal read");
    END;
    count := AmigaDOS.Read(file.handle, ADR(bytes[0]), NUMBER(bytes), error);
    IF count < 0 THEN
      OSErrorAmiga.Raise("Read", error);
    END;
    RETURN count;
  END FileRead;

PROCEDURE FileWrite(file: File.T; READONLY bytes: ARRAY OF File.Byte)
  RAISES {OSError.E} =
  VAR error := 0;
      count: INTEGER;
      remaining := NUMBER(bytes);
      next: ADDRESS;
  BEGIN
    CheckOpen(file);
    IF NOT file.writable THEN
      RAISE BadHandle;
    END;
    IF remaining = 0 THEN
      RETURN;
    END;
    next := ADR(bytes[0]);
    WHILE remaining > 0 DO
      count := AmigaDOS.Write(file.handle, next, remaining, error);
      IF count <= 0 THEN
        OSErrorAmiga.Raise("Write", error);
      END;
      INC(next, count);
      DEC(remaining, count);
    END;
  END FileWrite;

PROCEDURE StatusPath(path: Pathname.T): File.Status RAISES {OSError.E} =
  VAR directory := 0;
      size := 0;
      days := 0;
      minutes := 0;
      ticks := 0;
      error := 0;
  BEGIN
    IF NOT Pathname.Valid(path) THEN
      OSErrorAmiga.Raise("invalid path", 0);
    END;
    IF NOT AmigaDOS.Status(path, directory, size, days, minutes,
                           ticks, error) THEN
      OSErrorAmiga.Raise("Status", error);
    END;
    RETURN StatusFromInfo(directory, size, days, minutes, ticks);
  END StatusPath;

PROCEDURE StatusFromInfo(directory, size, days, minutes,
                         ticks: INTEGER): File.Status RAISES {OSError.E} =
  VAR status: File.Status;
  BEGIN
    IF directory = 0 AND size < 0 THEN
      OSErrorAmiga.Raise("negative size", 0);
    END;
    IF directory # 0 THEN
      status.type := FS.DirectoryFileType;
      status.size := 0L;
    ELSE
      status.type := RegularFile.FileType;
      status.size := VAL(size, LONGCARD);
    END;
    status.modificationTime := 252460800.0D0 +
      FLOAT(days, LONGREAL) * 86400.0D0 +
      FLOAT(minutes, LONGREAL) * 60.0D0 +
      FLOAT(ticks, LONGREAL) / 50.0D0;
    RETURN status;
  END StatusFromInfo;

PROCEDURE FileStatus(file: File.T): File.Status RAISES {OSError.E} =
  VAR status: File.Status;
      directory := 0;
      size := 0;
      days := 0;
      minutes := 0;
      ticks := 0;
      error := 0;
      result: INTEGER;
  BEGIN
    CheckOpen(file);
    IF ISTYPE(file, Terminal.T) THEN
      status.type := Terminal.FileType;
      status.modificationTime := 0.0D0;
      status.size := 0L;
      RETURN status;
    END;
    result := AmigaDOS.StatusHandle(file.handle, directory, size, days,
                                    minutes, ticks, error);
    IF result < 0 THEN
      RETURN StatusPath(file.path);
    END;
    IF result = 0 THEN
      OSErrorAmiga.Raise("ExamineFH", error);
    END;
    RETURN StatusFromInfo(directory, size, days, minutes, ticks);
  END FileStatus;

PROCEDURE FileClose(file: File.T) RAISES {OSError.E} =
  VAR error := 0;
      closed := TRUE;
  BEGIN
    CheckOpen(file);
    IF file.owned THEN
      closed := AmigaDOS.Close(file.handle, error);
    END;
    file.closed := TRUE;
    file.handle := AmigaDOS.NoHandle;
    IF NOT closed THEN
      OSErrorAmiga.Raise("Close", error);
    END;
  END FileClose;

PROCEDURE RegularFileSeek(file: RegularFile.T;
                          origin: RegularFile.Origin;
                          offset: INTEGER): INTEGER RAISES {OSError.E} =
  VAR error := 0;
      position: INTEGER;
  BEGIN
    CheckOpen(file);
    position := AmigaDOS.Seek(file.handle, offset,
      VAL(ORD(origin), AmigaDOS.Origin), error);
    IF position < 0 THEN
      OSErrorAmiga.Raise("Seek", error);
    END;
    RETURN position;
  END RegularFileSeek;

PROCEDURE RegularFileFlush(<*UNUSED*> file: RegularFile.T)
  RAISES {OSError.E} =
  BEGIN
    OSErrorAmiga.Unsupported("RegularFile.flush stable storage");
  END RegularFileFlush;

PROCEDURE RegularFileLock(<*UNUSED*> file: RegularFile.T): BOOLEAN
  RAISES {OSError.E} =
  BEGIN
    OSErrorAmiga.Unsupported("RegularFile.lock");
    RETURN FALSE;
  END RegularFileLock;

PROCEDURE RegularFileUnlock(<*UNUSED*> file: RegularFile.T)
  RAISES {OSError.E} =
  BEGIN
    OSErrorAmiga.Unsupported("RegularFile.unlock");
  END RegularFileUnlock;

BEGIN
END FileAmiga.
