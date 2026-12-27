<*EXTERNAL*> UNSAFE INTERFACE AmigaExecC;

IMPORT Ctypes;

<*EXTERNAL "AmigaExecC__OpenLibrary"*>
PROCEDURE OpenLibrary(name: Ctypes.char_star; minimumVersion: INTEGER): ADDRESS;

<*EXTERNAL "AmigaExecC__CloseLibrary"*>
PROCEDURE CloseLibrary(library: ADDRESS);

<*EXTERNAL "AmigaExecC__CurrentTask"*>
PROCEDURE CurrentTask(): ADDRESS;

<*EXTERNAL "AmigaExecC__SystemVersion"*>
PROCEDURE SystemVersion(VAR version, revision: INTEGER);

<*EXTERNAL "AmigaExecC__AvailableMemory"*>
PROCEDURE AvailableMemory(kind, largest: INTEGER): INTEGER;

END AmigaExecC.
