<*EXTERNAL*> UNSAFE INTERFACE AmigaDOSC;

IMPORT Ctypes;

<*EXTERNAL "AmigaDOSC__OpenRead"*>
PROCEDURE OpenRead(path: Ctypes.char_star; VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__OpenNew"*>
PROCEDURE OpenNew(path: Ctypes.char_star; VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__OpenReadWrite"*>
PROCEDURE OpenReadWrite(path: Ctypes.char_star; VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__Read"*>
PROCEDURE Read(handle: INTEGER; buffer: ADDRESS; length: INTEGER;
               VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__Write"*>
PROCEDURE Write(handle: INTEGER; buffer: ADDRESS; length: INTEGER;
                VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__Seek"*>
PROCEDURE Seek(handle: INTEGER; offset, origin: INTEGER;
               VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__Close"*>
PROCEDURE Close(handle: INTEGER; VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__DeleteFile"*>
PROCEDURE DeleteFile(path: Ctypes.char_star; VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__CreateDirectory"*>
PROCEDURE CreateDirectory(path: Ctypes.char_star;
                          VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__Rename"*>
PROCEDURE Rename(oldPath, newPath: Ctypes.char_star;
                 VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__Status"*>
PROCEDURE Status(path: Ctypes.char_star; VAR directory, size, days, minutes,
                 ticks, error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__StatusHandle"*>
PROCEDURE StatusHandle(handle: INTEGER; VAR directory, size, days, minutes,
                       ticks, error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__OpenIterator"*>
PROCEDURE OpenIterator(path: Ctypes.char_star; VAR error: INTEGER): ADDRESS;

<*EXTERNAL "AmigaDOSC__NextIterator"*>
PROCEDURE NextIterator(iterator: ADDRESS; VAR name: Ctypes.char_star;
                       VAR directory, size, days, minutes, ticks,
                           error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__CloseIterator"*>
PROCEDURE CloseIterator(iterator: ADDRESS);

<*EXTERNAL "AmigaDOSC__GetWorkingDirectory"*>
PROCEDURE GetWorkingDirectory(path: ADDRESS; capacity: INTEGER;
                              VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__SetWorkingDirectory"*>
PROCEDURE SetWorkingDirectory(path: Ctypes.char_star;
                              VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaDOSC__Input"*>
PROCEDURE Input(): INTEGER;

<*EXTERNAL "AmigaDOSC__Output"*>
PROCEDURE Output(): INTEGER;

END AmigaDOSC.
