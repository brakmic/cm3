<*EXTERNAL*> UNSAFE INTERFACE DosFileProbeC;

IMPORT Ctypes;

<*EXTERNAL "DosFileProbeC__Check"*>
PROCEDURE Check(path, contents: Ctypes.char_star; length: INTEGER): INTEGER;

END DosFileProbeC.
