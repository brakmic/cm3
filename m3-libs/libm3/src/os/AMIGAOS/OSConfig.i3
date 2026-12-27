INTERFACE OSConfig;

CONST
  ArcSep: CHAR = '/';
  PathSep: CHAR = ';';
  LineSep: TEXT = "\n";
  UnixEpoch: LONGREAL = 0.0D0;

PROCEDURE HostName(): TEXT;
PROCEDURE HostArchitecture(): TEXT;
PROCEDURE OSName(): TEXT;
PROCEDURE OSVersion(): TEXT;
PROCEDURE UserName(): TEXT;
PROCEDURE UserHome(): TEXT;

END OSConfig.
