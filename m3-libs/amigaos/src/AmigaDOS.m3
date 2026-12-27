UNSAFE MODULE AmigaDOS;

IMPORT AmigaDOSC, Ctypes, M3toC;

PROCEDURE OpenRead(path: TEXT; VAR error: INTEGER): Handle =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.OpenRead(cPath, error);
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END OpenRead;

PROCEDURE OpenNew(path: TEXT; VAR error: INTEGER): Handle =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.OpenNew(cPath, error);
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END OpenNew;

PROCEDURE OpenReadWrite(path: TEXT; VAR error: INTEGER): Handle =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.OpenReadWrite(cPath, error);
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END OpenReadWrite;

PROCEDURE Read(handle: Handle; buffer: ADDRESS; length: INTEGER;
               VAR error: INTEGER): INTEGER =
  BEGIN
    RETURN AmigaDOSC.Read(handle, buffer, length, error);
  END Read;

PROCEDURE Write(handle: Handle; buffer: ADDRESS; length: INTEGER;
                VAR error: INTEGER): INTEGER =
  BEGIN
    RETURN AmigaDOSC.Write(handle, buffer, length, error);
  END Write;

PROCEDURE Seek(handle: Handle; offset: INTEGER; origin: Origin;
               VAR error: INTEGER): INTEGER =
  BEGIN
    RETURN AmigaDOSC.Seek(handle, offset, ORD(origin) - 1, error);
  END Seek;

PROCEDURE Close(handle: Handle; VAR error: INTEGER): BOOLEAN =
  BEGIN
    IF handle = NoHandle THEN
      error := 0;
      RETURN TRUE;
    END;
    RETURN AmigaDOSC.Close(handle, error) # 0;
  END Close;

PROCEDURE DeleteFile(path: TEXT; VAR error: INTEGER): BOOLEAN =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.DeleteFile(cPath, error) # 0;
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END DeleteFile;

PROCEDURE CreateDirectory(path: TEXT; VAR error: INTEGER): BOOLEAN =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.CreateDirectory(cPath, error) # 0;
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END CreateDirectory;

PROCEDURE Rename(oldPath, newPath: TEXT; VAR error: INTEGER): BOOLEAN =
  VAR cOldPath := M3toC.CopyTtoS(oldPath);
  BEGIN
    TRY
      VAR cNewPath := M3toC.CopyTtoS(newPath);
      BEGIN
        TRY
          RETURN AmigaDOSC.Rename(cOldPath, cNewPath, error) # 0;
        FINALLY
          M3toC.FreeCopiedS(cNewPath);
        END;
      END;
    FINALLY
      M3toC.FreeCopiedS(cOldPath);
    END;
  END Rename;

PROCEDURE Status(path: TEXT; VAR directory, size, days, minutes, ticks,
                 error: INTEGER): BOOLEAN =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.Status(cPath, directory, size, days, minutes,
                              ticks, error) # 0;
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END Status;

PROCEDURE StatusHandle(handle: Handle; VAR directory, size, days, minutes,
                       ticks, error: INTEGER): INTEGER =
  BEGIN
    RETURN AmigaDOSC.StatusHandle(handle, directory, size, days, minutes,
                                  ticks, error);
  END StatusHandle;

PROCEDURE OpenIterator(path: TEXT; VAR error: INTEGER): IteratorHandle =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.OpenIterator(cPath, error);
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END OpenIterator;

PROCEDURE NextIterator(iterator: IteratorHandle; VAR name: TEXT;
                       VAR directory, size, days, minutes, ticks,
                           error: INTEGER): INTEGER =
  VAR cName: Ctypes.char_star;
      result: INTEGER;
  BEGIN
    result := AmigaDOSC.NextIterator(iterator, cName, directory, size,
                                     days, minutes, ticks, error);
    IF result = 1 THEN
      name := M3toC.CopyStoT(cName);
    END;
    RETURN result;
  END NextIterator;

PROCEDURE CloseIterator(iterator: IteratorHandle) =
  BEGIN
    IF iterator # NoIteratorHandle THEN
      AmigaDOSC.CloseIterator(iterator);
    END;
  END CloseIterator;

PROCEDURE GetWorkingDirectory(VAR error: INTEGER): TEXT =
  VAR path: ARRAY [0..255] OF Ctypes.char;
  BEGIN
    IF AmigaDOSC.GetWorkingDirectory(ADR(path[0]), NUMBER(path), error) = 0 THEN
      RETURN NIL;
    END;
    RETURN M3toC.CopyStoT(ADR(path[0]));
  END GetWorkingDirectory;

PROCEDURE SetWorkingDirectory(path: TEXT; VAR error: INTEGER): BOOLEAN =
  VAR cPath := M3toC.CopyTtoS(path);
  BEGIN
    TRY
      RETURN AmigaDOSC.SetWorkingDirectory(cPath, error) # 0;
    FINALLY
      M3toC.FreeCopiedS(cPath);
    END;
  END SetWorkingDirectory;

PROCEDURE Input(): Handle =
  BEGIN
    RETURN AmigaDOSC.Input();
  END Input;

PROCEDURE Output(): Handle =
  BEGIN
    RETURN AmigaDOSC.Output();
  END Output;

BEGIN
END AmigaDOS.
