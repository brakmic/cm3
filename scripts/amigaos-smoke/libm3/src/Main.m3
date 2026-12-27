MODULE Main;

IMPORT File, FileRd, FileWr, FS, OSError, Params, Pathname, Process,
       Rd, RegularFile, RTIO, RTParams, RTProcess, Text, Thread, Wr;

CONST FilePath = "cm3-libm3-file-probe";
CONST RenamePath = "cm3-libm3-rename-probe";
CONST DirectoryPath = "cm3-libm3-directory-probe";
CONST DirectoryEntryPath = "cm3-libm3-directory-probe/entry";
CONST DirectoryEntryName = "entry";
CONST BufferedContent = "CM3 buffered";
CONST FirstArgument = "cm3-alpha";
CONST SecondArgument = "two words";

PROCEDURE Report(message: TEXT): BOOLEAN =
  VAR writer: FileWr.T;
  BEGIN
    IF NOT RTParams.IsPresent("headless") THEN RETURN TRUE END;

    (* Write a guest result directly so Shell output cannot imply a pass. *)
    TRY
      writer := FileWr.Open("CM3OUT:Result");
      Wr.PutText(writer, message);
      Wr.Close(writer);
      RETURN TRUE;
    EXCEPT
    | OSError.E, Wr.Failure, Thread.Alerted => RETURN FALSE;
    END;
  END Report;

VAR
  file: File.T := NIL;
  created := FALSE;
  renamed := FALSE;
  directoryCreated := FALSE;
  directoryEntryCreated := FALSE;
  workingDirectoryChanged := FALSE;
  workingDirectoryBeforeTest: Pathname.T := NIL;
  iterator: FS.Iterator := NIL;
  stage: TEXT := "start";
  contents := ARRAY [0..3] OF File.Byte{67, 77, 51, 10};
  readback: ARRAY [0..3] OF File.Byte;
  extra := ARRAY [0..0] OF File.Byte{33};
  status: File.Status;

PROCEDURE CheckBufferedIO() =
  VAR writer: FileWr.T;
      reader: FileRd.T;
  BEGIN
    TRY
      stage := "buffered write";
      writer := FileWr.Open(FilePath);
      created := TRUE;
      Wr.PutText(writer, BufferedContent);
      Wr.Close(writer);

      stage := "buffered read";
      reader := FileRd.Open(FilePath);
      IF Rd.Length(reader) # Text.Length(BufferedContent) THEN
        Fail("buffered length");
      END;
      FOR index := 0 TO Text.Length(BufferedContent) - 1 DO
        IF Rd.GetChar(reader) # Text.GetChar(BufferedContent, index) THEN
          Fail("buffered readback");
        END;
      END;
      Rd.Close(reader);

      stage := "buffered delete";
      FS.DeleteFile(FilePath);
      created := FALSE;
    EXCEPT
    | OSError.E => Fail(stage);
    | Wr.Failure => Fail(stage);
    | Rd.Failure => Fail(stage);
    | Rd.EndOfFile => Fail(stage);
    | Thread.Alerted => Fail(stage);
    END;
  END CheckBufferedIO;

PROCEDURE CheckPath() =
  BEGIN
    IF NOT Pathname.Valid("DF0:dir/file") OR
       NOT Pathname.Absolute("DF0:dir/file") OR
       NOT Text.Equal(Pathname.Prefix("DF0:dir/file"), "DF0:dir") OR
       NOT Text.Equal(Pathname.Last("DF0:dir/file"), "file") OR
       NOT Text.Equal(Pathname.Join("DF0:dir", "file"),
                      "DF0:dir/file") THEN
      Fail("path syntax");
    END;
    TRY
      IF NOT Text.Equal(
          Pathname.Compose(Pathname.Decompose("DF0:dir/file")),
          "DF0:dir/file") THEN
        Fail("path round trip");
      END;
    EXCEPT Pathname.Invalid =>
      Fail("path round trip exception");
    END;
  END CheckPath;

PROCEDURE CheckArguments() =
  BEGIN
    stage := "quoted command arguments";
    IF Params.Count # 3 OR Text.Length(Params.Get(0)) = 0 OR
       NOT Text.Equal(Params.Get(1), FirstArgument) OR
       NOT Text.Equal(Params.Get(2), SecondArgument) THEN
      Fail("quoted command arguments");
    END;
    RTIO.PutText("CM3 quoted arguments passed\n");

    stage := "runtime arguments";
    IF NOT RTParams.IsPresent("cm3probe") OR
       NOT Text.Equal(RTParams.Value("cm3probe"), "ok") THEN
      Fail("runtime arguments");
    END;
    RTIO.PutText("CM3 runtime arguments passed\n");
    RTIO.PutText("CM3 command arguments passed\n");
  END CheckArguments;

PROCEDURE CheckRename() =
  BEGIN
    TRY
      TRY
        file := FS.OpenFileReadonly(RenamePath);
        file.close();
        file := NIL;
        Fail("existing rename destination");
      EXCEPT OSError.E =>
      END;

      stage := "rename create";
      file := FS.OpenFile(FilePath, create := FS.CreateOption.Always);
      created := TRUE;
      file.write(contents);
      file.close();
      file := NIL;

      stage := "rename";
      FS.Rename(FilePath, RenamePath);
      created := FALSE;
      renamed := TRUE;

      TRY
        file := FS.OpenFileReadonly(FilePath);
        file.close();
        file := NIL;
        Fail("rename left source");
      EXCEPT OSError.E =>
      END;

      stage := "rename status";
      status := FS.Status(RenamePath);
      IF status.type # RegularFile.FileType OR
         status.size # VAL(NUMBER(contents), LONGCARD) THEN
        Fail("rename status");
      END;

      stage := "rename read";
      file := FS.OpenFileReadonly(RenamePath);
      IF file.read(readback) # NUMBER(contents) THEN
        Fail("rename read length");
      END;
      FOR index := FIRST(contents) TO LAST(contents) DO
        IF readback[index] # contents[index] THEN
          Fail("rename readback");
        END;
      END;
      file.close();
      file := NIL;

      stage := "rename delete";
      FS.DeleteFile(RenamePath);
      renamed := FALSE;
    EXCEPT OSError.E =>
      Fail(stage);
    END;
  END CheckRename;

PROCEDURE CheckWorkingDirectory() =
  VAR currentDirectory: Pathname.T;
      absoluteEntry: Pathname.T;
      expectedDirectory: Pathname.T;
      volumeRoot: Pathname.T;
      rootArcs: Pathname.Arcs;
  BEGIN
    TRY
      stage := "get working directory";
      workingDirectoryBeforeTest := Process.GetWorkingDirectory();
      stage := "validate working directory";
      IF NOT Pathname.Absolute(workingDirectoryBeforeTest) OR
         FS.Status(workingDirectoryBeforeTest).type #
             FS.DirectoryFileType THEN
        Fail("initial working directory");
      END;

      stage := "reject file working directory";
      TRY
        Process.SetWorkingDirectory(DirectoryEntryPath);
        Fail("file accepted as working directory");
      EXCEPT OSError.E =>
      END;

      stage := "open file before directory change";
      file := FS.OpenFileReadonly(DirectoryEntryPath);

      stage := "change working directory";
      Process.SetWorkingDirectory(DirectoryPath);
      workingDirectoryChanged := TRUE;

      stage := "check working directory";
      currentDirectory := Process.GetWorkingDirectory();
      expectedDirectory := Pathname.Join(workingDirectoryBeforeTest,
                                         DirectoryPath);
      IF NOT Text.Equal(currentDirectory, expectedDirectory) THEN
        Fail("working directory path");
      END;

      stage := "status open file after directory change";
      status := file.status();
      IF status.type # RegularFile.FileType OR
         status.size # VAL(NUMBER(contents), LONGCARD) THEN
        Fail("open file status after directory change");
      END;
      file.close();
      file := NIL;
      RTIO.PutText("CM3 read handle status passed\n");

      stage := "restore directory before writable status";
      Process.SetWorkingDirectory(workingDirectoryBeforeTest);
      workingDirectoryChanged := FALSE;

      stage := "open writable file before directory change";
      file := FS.OpenFile(DirectoryEntryPath, truncate := FALSE,
                          create := FS.CreateOption.Never);
      stage := "write existing file without truncation";
      file.write(contents);
      stage := "change directory for writable status";
      Process.SetWorkingDirectory(DirectoryPath);
      workingDirectoryChanged := TRUE;

      stage := "status writable file after directory change";
      status := file.status();
      IF status.type # RegularFile.FileType OR
         status.size # VAL(NUMBER(contents), LONGCARD) THEN
        Fail("writable file status after directory change");
      END;
      file.close();
      file := NIL;
      RTIO.PutText("CM3 write handle status passed\n");

      stage := "normalize parent path";
      IF NOT Text.Equal(FS.GetAbsolutePathname(Pathname.Parent),
                        workingDirectoryBeforeTest) OR
         NOT Text.Equal(FS.GetAbsolutePathname(
                          Pathname.Join(currentDirectory, Pathname.Parent)),
                        workingDirectoryBeforeTest) THEN
        Fail("parent absolute path");
      END;

      stage := "normalize current path";
      IF NOT Text.Equal(FS.GetAbsolutePathname(Pathname.Current),
                        currentDirectory) THEN
        Fail("current absolute path");
      END;

      stage := "normalize volume root";
      rootArcs := Pathname.Decompose(workingDirectoryBeforeTest);
      volumeRoot := rootArcs.getlo();
      IF NOT Text.Equal(FS.GetAbsolutePathname(":"), volumeRoot) OR
         NOT Text.Equal(FS.GetAbsolutePathname(
                          ":" & DirectoryEntryName),
                        Pathname.Join(volumeRoot, DirectoryEntryName)) THEN
        Fail("volume root absolute path");
      END;

      stage := "absolute relative path";
      absoluteEntry := FS.GetAbsolutePathname(DirectoryEntryName);
      IF NOT Pathname.Absolute(absoluteEntry) OR
         FS.Status(absoluteEntry).size #
             VAL(NUMBER(contents), LONGCARD) THEN
        Fail("absolute entry path");
      END;

      stage := "open relative to working directory";
      file := FS.OpenFileReadonly(DirectoryEntryName);
      IF file.read(readback) # NUMBER(contents) THEN
        Fail("relative file read");
      END;
      file.close();
      file := NIL;

      stage := "restore working directory";
      Process.SetWorkingDirectory(workingDirectoryBeforeTest);
      workingDirectoryChanged := FALSE;
      IF NOT Text.Equal(Process.GetWorkingDirectory(),
                        workingDirectoryBeforeTest) THEN
        Fail("working directory restore");
      END;
    EXCEPT OSError.E =>
      Fail(stage);
    | Pathname.Invalid =>
      Fail(stage);
    END;
  END CheckWorkingDirectory;

PROCEDURE CheckDirectory() =
  VAR name: TEXT;
  BEGIN
    TRY
      TRY
        EVAL FS.Status(DirectoryPath);
        Fail("existing directory path");
      EXCEPT OSError.E =>
      END;

      stage := "directory create";
      FS.CreateDirectory(DirectoryPath);
      directoryCreated := TRUE;

      stage := "directory status";
      status := FS.Status(DirectoryPath);
      IF status.type # FS.DirectoryFileType THEN
        Fail("directory type");
      END;

      stage := "iterate empty directory";
      iterator := FS.Iterate(DirectoryPath);
      IF iterator.next(name) THEN
        Fail("empty directory has an entry");
      END;
      iterator.close();
      iterator := NIL;

      stage := "directory entry create";
      file := FS.OpenFile(DirectoryEntryPath,
                          create := FS.CreateOption.Always);
      directoryEntryCreated := TRUE;
      file.write(contents);
      file.close();
      file := NIL;

      stage := "iterate with status";
      iterator := FS.Iterate(DirectoryPath);
      IF NOT iterator.nextWithStatus(name, status) OR
         NOT Text.Equal(name, DirectoryEntryName) OR
         status.type # RegularFile.FileType OR
         status.size # VAL(NUMBER(contents), LONGCARD) THEN
        Fail("directory entry status");
      END;
      IF iterator.nextWithStatus(name, status) THEN
        Fail("extra directory entry");
      END;
      iterator.close();
      iterator := NIL;

      stage := "iterate names";
      iterator := FS.Iterate(DirectoryPath);
      IF NOT iterator.next(name) OR
         NOT Text.Equal(name, DirectoryEntryName) OR
         iterator.next(name) THEN
        Fail("directory entry name");
      END;
      iterator.close();
      iterator := NIL;

      stage := "reject file iterator";
      TRY
        iterator := FS.Iterate(DirectoryEntryPath);
        Fail("file accepted as directory");
      EXCEPT OSError.E =>
      END;

      CheckWorkingDirectory();

      stage := "directory entry delete";
      FS.DeleteFile(DirectoryEntryPath);
      directoryEntryCreated := FALSE;

      stage := "directory delete";
      FS.DeleteDirectory(DirectoryPath);
      directoryCreated := FALSE;

      TRY
        EVAL FS.Status(DirectoryPath);
        Fail("directory remains after delete");
      EXCEPT OSError.E =>
      END;
    EXCEPT OSError.E =>
      Fail(stage);
    END;
  END CheckDirectory;

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    IF workingDirectoryChanged THEN
      TRY
        Process.SetWorkingDirectory(workingDirectoryBeforeTest);
      EXCEPT OSError.E =>
      END;
    END;
    IF file # NIL THEN
      TRY
        file.close();
      EXCEPT OSError.E =>
      END;
    END;
    IF created THEN
      TRY
        FS.DeleteFile(FilePath);
      EXCEPT OSError.E =>
      END;
    END;
    IF renamed THEN
      TRY
        FS.DeleteFile(RenamePath);
      EXCEPT OSError.E =>
      END;
    END;
    IF iterator # NIL THEN
      iterator.close();
    END;
    IF directoryEntryCreated THEN
      TRY
        FS.DeleteFile(DirectoryEntryPath);
      EXCEPT OSError.E =>
      END;
    END;
    IF directoryCreated THEN
      TRY
        FS.DeleteDirectory(DirectoryPath);
      EXCEPT OSError.E =>
      END;
    END;
    EVAL Report("FAIL " & reason & "\n");
    RTIO.PutText("CM3 libm3 file failed at " & reason & "\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  IF RTParams.IsPresent("headless") THEN
    TRY
      Process.SetWorkingDirectory("DF1:");
    EXCEPT OSError.E =>
      Fail("headless working directory");
    END;
  END;

  CheckArguments();
  CheckPath();
  IF Process.GetMyID() = Process.NullID THEN
    Fail("task identity");
  END;

  TRY
    file := FS.OpenFileReadonly(FilePath);
    file.close();
    file := NIL;
    Fail("existing test file");
  EXCEPT OSError.E =>
  END;

  TRY
    stage := "create";
    file := FS.OpenFile(FilePath, create := FS.CreateOption.Always);
    created := TRUE;

    stage := "write";
    file.write(contents);
    file.close();
    file := NIL;

    stage := "status";
    status := FS.Status(FilePath);
    IF status.type # RegularFile.FileType OR
       status.size # VAL(NUMBER(contents), LONGCARD) THEN
      Fail("file status");
    END;

    stage := "exclusive create";
    TRY
      file := FS.OpenFile(FilePath, create := FS.CreateOption.Always);
      Fail("exclusive create accepted an existing file");
    EXCEPT OSError.E =>
    END;

    stage := "open existing";
    file := FS.OpenFile(FilePath, truncate := FALSE,
                        create := FS.CreateOption.Never);
    TYPECASE file OF
    | RegularFile.T (regular) =>
      IF regular.seek(RegularFile.Origin.End, 0) # NUMBER(contents) THEN
        Fail("seek to end");
      END;
    ELSE
      Fail("regular file type");
    END;
    file.write(extra);
    file.close();
    file := NIL;

    stage := "reopen";
    file := FS.OpenFileReadonly(FilePath);
    status := file.status();
    IF status.type # RegularFile.FileType OR
       status.size # VAL(NUMBER(contents) + NUMBER(extra), LONGCARD) THEN
      Fail("handle status");
    END;
    stage := "read";
    IF file.read(readback) # NUMBER(contents) THEN
      Fail("short read");
    END;
    FOR index := FIRST(contents) TO LAST(contents) DO
      IF readback[index] # contents[index] THEN
        Fail("readback");
      END;
    END;
    VAR appended: ARRAY [0..0] OF File.Byte; BEGIN
      IF file.read(appended) # 1 OR appended[0] # extra[0] THEN
        Fail("appended byte");
      END;
    END;
    IF file.read(extra) # 0 THEN
      Fail("end of file");
    END;
    file.close();
    file := NIL;

    stage := "truncate";
    file := FS.OpenFile(FilePath, create := FS.CreateOption.Never);
    file.close();
    file := NIL;
    status := FS.Status(FilePath);
    IF status.size # 0L THEN
      Fail("truncated file size");
    END;

    stage := "delete";
    FS.DeleteFile(FilePath);
    created := FALSE;

    stage := "missing path";
    TRY
      file := FS.OpenFileReadonly(FilePath);
      Fail("deleted file still present");
    EXCEPT OSError.E =>
    END;
  EXCEPT OSError.E =>
    Fail(stage);
  END;

  CheckBufferedIO();
  CheckRename();
  CheckDirectory();

  RTIO.PutText("CM3 directory iteration passed\n");
  RTIO.PutText("CM3 working directory passed\n");
  RTIO.PutText("CM3 path normalization passed\n");
  RTIO.PutText("CM3 libm3 file passed\n");
  RTIO.Flush();
  IF NOT Report("PASS libm3 file\n") THEN
    Fail("result write");
  END;
END Main.
