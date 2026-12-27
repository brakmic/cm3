INTERFACE OSErrorAmiga;

IMPORT OSError;

PROCEDURE Raise(operation: TEXT; error: INTEGER) RAISES {OSError.E};
PROCEDURE Unsupported(operation: TEXT) RAISES {OSError.E};

END OSErrorAmiga.
