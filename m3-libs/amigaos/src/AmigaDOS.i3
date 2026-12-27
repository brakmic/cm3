UNSAFE INTERFACE AmigaDOS;

TYPE Handle = INTEGER;
TYPE Origin = {Beginning, Current, End};
TYPE IteratorHandle = ADDRESS;

CONST NoHandle: Handle = 0;
CONST NoIteratorHandle: IteratorHandle = NIL;

PROCEDURE OpenRead(path: TEXT; VAR error: INTEGER): Handle;
(* Opens an existing file for reading. A zero result means failure. *)

PROCEDURE OpenNew(path: TEXT; VAR error: INTEGER): Handle;
(* Creates or truncates a file. A zero result means failure. *)

PROCEDURE OpenReadWrite(path: TEXT; VAR error: INTEGER): Handle;
(* Opens an existing file for reading and writing without truncation.
   Uses shared access on DOS V34 and later. *)

PROCEDURE Read(handle: Handle; buffer: ADDRESS; length: INTEGER;
               VAR error: INTEGER): INTEGER;
(* Returns a byte count, zero at end of file, or minus one on failure. *)

PROCEDURE Write(handle: Handle; buffer: ADDRESS; length: INTEGER;
                VAR error: INTEGER): INTEGER;
(* Returns the number of bytes written, which can be less than length. *)

PROCEDURE Seek(handle: Handle; offset: INTEGER; origin: Origin;
               VAR error: INTEGER): INTEGER;
(* Returns the new file position, or minus one on failure. *)

PROCEDURE Close(handle: Handle; VAR error: INTEGER): BOOLEAN;
(* DOS V36 and later report close failures. DOS V34 has no usable status result,
   so this procedure reports success after closing on Kickstart 1.3. *)

PROCEDURE DeleteFile(path: TEXT; VAR error: INTEGER): BOOLEAN;

PROCEDURE CreateDirectory(path: TEXT; VAR error: INTEGER): BOOLEAN;
(* Creates a directory and releases the lock returned by AmigaDOS. *)

PROCEDURE Rename(oldPath, newPath: TEXT; VAR error: INTEGER): BOOLEAN;
(* Moves a file or directory within one volume. The destination must be free. *)

PROCEDURE Status(path: TEXT; VAR directory, size, days, minutes, ticks,
                 error: INTEGER): BOOLEAN;
(* Examines an existing path with a DOS lock. A nonzero directory value
   identifies a directory. The date fields use the AmigaDOS DateStamp. *)

PROCEDURE StatusHandle(handle: Handle; VAR directory, size, days, minutes,
                       ticks, error: INTEGER): INTEGER;
(* Returns one on success, zero on failure, or minus one on DOS V34 where
   ExamineFH is unavailable. The caller must pass an open file handle. *)

PROCEDURE OpenIterator(path: TEXT; VAR error: INTEGER): IteratorHandle;
(* Locks and examines a directory. The caller must close the iterator. *)

PROCEDURE NextIterator(iterator: IteratorHandle; VAR name: TEXT;
                       VAR directory, size, days, minutes, ticks,
                           error: INTEGER): INTEGER;
(* Returns one for an entry, zero at the end, or minus one on failure. *)

PROCEDURE CloseIterator(iterator: IteratorHandle);

PROCEDURE GetWorkingDirectory(VAR error: INTEGER): TEXT;
(* Returns the current directory with its volume name, or NIL on failure. *)

PROCEDURE SetWorkingDirectory(path: TEXT; VAR error: INTEGER): BOOLEAN;
(* Changes the current directory after checking that the path is a directory. *)

PROCEDURE Input(): Handle;
PROCEDURE Output(): Handle;

(* A nonzero error is the AmigaDOS IoErr value captured immediately after a
   failed call. Read and Write require a valid handle and nonnegative length. *)

END AmigaDOS.
