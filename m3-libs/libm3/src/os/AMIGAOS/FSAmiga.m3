UNSAFE MODULE FSAmiga EXPORTS FS;

IMPORT AmigaDOS, File, FileAmiga, OSError, OSErrorAmiga,
       Pathname, Process, Text, Time;

CONST ObjectNotFound = 205;

REVEAL Iterator = PublicIterator BRANDED OBJECT
  handle: AmigaDOS.IteratorHandle;
  closed := FALSE;
OVERRIDES
  next := IteratorNext;
  nextWithStatus := IteratorNextWithStatus;
  close := IteratorClose;
END;

EXCEPTION IteratorClosed;
<*FATAL IteratorClosed*>

PROCEDURE IteratorNext(iter: Iterator;
                       VAR (*OUT*) name: TEXT): BOOLEAN =
  VAR directory, size, days, minutes, ticks, error := 0;
      result: INTEGER;
  BEGIN
    IF iter.closed THEN RAISE IteratorClosed END;
    result := AmigaDOS.NextIterator(iter.handle, name, directory, size,
                                    days, minutes, ticks, error);
    RETURN result = 1;
  END IteratorNext;

PROCEDURE IteratorNextWithStatus(iter: Iterator;
                                 VAR (*OUT*) name: TEXT;
                                 VAR (*OUT*) stat: File.Status): BOOLEAN
  RAISES {OSError.E} =
  VAR directory, size, days, minutes, ticks, error := 0;
      result: INTEGER;
  BEGIN
    IF iter.closed THEN RAISE IteratorClosed END;
    result := AmigaDOS.NextIterator(iter.handle, name, directory, size,
                                    days, minutes, ticks, error);
    IF result < 0 THEN
      OSErrorAmiga.Raise("ExNext", error);
    END;
    IF result = 0 THEN RETURN FALSE END;
    stat := FileAmiga.StatusFromInfo(directory, size, days, minutes, ticks);
    RETURN TRUE;
  END IteratorNextWithStatus;

PROCEDURE IteratorClose(iter: Iterator) =
  BEGIN
    IF NOT iter.closed THEN
      AmigaDOS.CloseIterator(iter.handle);
      iter.handle := AmigaDOS.NoIteratorHandle;
      iter.closed := TRUE;
    END;
  END IteratorClose;

PROCEDURE RequirePath(path: Pathname.T) RAISES {OSError.E} =
  BEGIN
    IF NOT Pathname.Valid(path) THEN
      OSErrorAmiga.Raise("invalid path", 0);
    END;
  END RequirePath;

PROCEDURE Existing(path: Pathname.T; VAR directory: BOOLEAN): BOOLEAN
  RAISES {OSError.E} =
  VAR isDirectory := 0;
      size := 0;
      days := 0;
      minutes := 0;
      ticks := 0;
      error := 0;
  BEGIN
    RequirePath(path);
    IF AmigaDOS.Status(path, isDirectory, size, days, minutes,
                       ticks, error) THEN
      directory := isDirectory # 0;
      RETURN TRUE;
    END;
    IF error # ObjectNotFound THEN
      OSErrorAmiga.Raise("Status", error);
    END;
    directory := FALSE;
    RETURN FALSE;
  END Existing;

PROCEDURE GetAbsolutePathname(path: Pathname.T): Pathname.T
  RAISES {OSError.E} =
  VAR input, result, workingDirectory: Pathname.Arcs;
      root, arc: TEXT;
  BEGIN
    RequirePath(path);
    TRY
      input := Pathname.Decompose(path);
      root := input.remlo();
      IF root = NIL THEN
        result := Pathname.Decompose(Process.GetWorkingDirectory());
      ELSE
        result := NEW(Pathname.Arcs).init();
        IF Text.Equal(root, ":") THEN
          workingDirectory :=
            Pathname.Decompose(Process.GetWorkingDirectory());
          result.addhi(workingDirectory.getlo());
        ELSE
          result.addhi(root);
        END;
      END;

      WHILE input.size() > 0 DO
        arc := input.remlo();
        IF Text.Equal(arc, Pathname.Parent) THEN
          IF result.size() > 1 THEN
            EVAL result.remhi();
          END;
        ELSIF NOT Text.Equal(arc, Pathname.Current) THEN
          result.addhi(arc);
        END;
      END;
      RETURN Pathname.Compose(result);
    EXCEPT Pathname.Invalid =>
      OSErrorAmiga.Raise("invalid path", 0);
      RETURN NIL;
    END;
  END GetAbsolutePathname;

PROCEDURE OpenFile(path: Pathname.T; truncate: BOOLEAN := TRUE;
                   create: CreateOption := CreateOption.Ok;
                   template: File.T := NIL;
                   access: AccessOption := AccessOption.Default): File.T
  RAISES {OSError.E} =
  VAR directory := FALSE;
      exists: BOOLEAN;
      handle: AmigaDOS.Handle;
      absolutePath: Pathname.T;
      error := 0;
  BEGIN
    IF template # NIL OR access # AccessOption.Default THEN
      OSErrorAmiga.Unsupported("file access options");
    END;
    absolutePath := GetAbsolutePathname(path);
    exists := Existing(path, directory);
    IF directory THEN
      OSErrorAmiga.Raise("open directory", 0);
    END;
    IF exists AND create = CreateOption.Always THEN
      OSErrorAmiga.Raise("file exists", 203);
    END;
    IF NOT exists AND create = CreateOption.Never THEN
      OSErrorAmiga.Raise("file missing", ObjectNotFound);
    END;
    IF NOT exists OR truncate THEN
      handle := AmigaDOS.OpenNew(path, error);
    ELSE
      handle := AmigaDOS.OpenReadWrite(path, error);
    END;
    IF handle = AmigaDOS.NoHandle THEN
      OSErrorAmiga.Raise("OpenFile", error);
    END;
    RETURN FileAmiga.NewRegular(handle, absolutePath, TRUE, TRUE);
  END OpenFile;

PROCEDURE OpenFileReadonly(path: Pathname.T): File.T
  RAISES {OSError.E} =
  VAR directory := FALSE;
      handle: AmigaDOS.Handle;
      absolutePath: Pathname.T;
      error := 0;
  BEGIN
    absolutePath := GetAbsolutePathname(path);
    IF NOT Existing(path, directory) THEN
      OSErrorAmiga.Raise("file missing", ObjectNotFound);
    END;
    IF directory THEN
      OSErrorAmiga.Raise("open directory", 0);
    END;
    handle := AmigaDOS.OpenRead(path, error);
    IF handle = AmigaDOS.NoHandle THEN
      OSErrorAmiga.Raise("OpenFileReadonly", error);
    END;
    RETURN FileAmiga.NewRegular(handle, absolutePath, TRUE, FALSE);
  END OpenFileReadonly;

PROCEDURE CreateDirectory(path: Pathname.T)
  RAISES {OSError.E} =
  VAR error := 0;
  BEGIN
    RequirePath(path);
    IF NOT AmigaDOS.CreateDirectory(path, error) THEN
      OSErrorAmiga.Raise("CreateDirectory", error);
    END;
  END CreateDirectory;

PROCEDURE DeleteDirectory(path: Pathname.T)
  RAISES {OSError.E} =
  VAR directory := FALSE;
      error := 0;
  BEGIN
    IF NOT Existing(path, directory) THEN
      OSErrorAmiga.Raise("directory missing", ObjectNotFound);
    END;
    IF NOT directory THEN
      OSErrorAmiga.Raise("delete file as directory", 0);
    END;
    IF NOT AmigaDOS.DeleteFile(path, error) THEN
      OSErrorAmiga.Raise("DeleteDirectory", error);
    END;
  END DeleteDirectory;

PROCEDURE DeleteFile(path: Pathname.T) RAISES {OSError.E} =
  VAR directory := FALSE;
      error := 0;
  BEGIN
    IF NOT Existing(path, directory) THEN
      OSErrorAmiga.Raise("file missing", ObjectNotFound);
    END;
    IF directory THEN
      OSErrorAmiga.Raise("delete directory as file", 0);
    END;
    IF NOT AmigaDOS.DeleteFile(path, error) THEN
      OSErrorAmiga.Raise("DeleteFile", error);
    END;
  END DeleteFile;

PROCEDURE Rename(oldPath, newPath: Pathname.T)
  RAISES {OSError.E} =
  VAR error := 0;
  BEGIN
    RequirePath(oldPath);
    RequirePath(newPath);
    IF NOT AmigaDOS.Rename(oldPath, newPath, error) THEN
      OSErrorAmiga.Raise("Rename", error);
    END;
  END Rename;

PROCEDURE Iterate(path: Pathname.T): Iterator
  RAISES {OSError.E} =
  VAR handle: AmigaDOS.IteratorHandle;
      error := 0;
  BEGIN
    RequirePath(path);
    handle := AmigaDOS.OpenIterator(path, error);
    IF handle = AmigaDOS.NoIteratorHandle THEN
      OSErrorAmiga.Raise("Iterate", error);
    END;
    RETURN NEW(Iterator, handle := handle);
  END Iterate;

PROCEDURE Status(path: Pathname.T): File.Status RAISES {OSError.E} =
  BEGIN
    RETURN FileAmiga.StatusPath(path);
  END Status;

PROCEDURE SetModificationTime(<*UNUSED*> path: Pathname.T;
                              READONLY time: Time.T) RAISES {OSError.E} =
  BEGIN
    OSErrorAmiga.Unsupported("SetModificationTime");
  END SetModificationTime;

BEGIN
END FSAmiga.
