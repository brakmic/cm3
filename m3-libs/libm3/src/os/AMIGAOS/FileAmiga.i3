UNSAFE INTERFACE FileAmiga;

IMPORT AmigaDOS, File, OSError, Pathname;

TYPE T = File.Public OBJECT
    handle: AmigaDOS.Handle;
    path: Pathname.T;
    readable: BOOLEAN;
    writable: BOOLEAN;
    owned: BOOLEAN;
    closed: BOOLEAN;
  END;

REVEAL File.T <: T;

PROCEDURE NewRegular(handle: AmigaDOS.Handle; path: Pathname.T;
                     readable, writable: BOOLEAN): File.T;
PROCEDURE NewTerminal(handle: AmigaDOS.Handle;
                      readable, writable: BOOLEAN): File.T;
PROCEDURE StatusPath(path: Pathname.T): File.Status RAISES {OSError.E};
PROCEDURE StatusFromInfo(directory, size, days, minutes,
                         ticks: INTEGER): File.Status RAISES {OSError.E};

END FileAmiga.
