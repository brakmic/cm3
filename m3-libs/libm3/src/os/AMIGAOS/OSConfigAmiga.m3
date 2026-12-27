UNSAFE MODULE OSConfigAmiga EXPORTS OSConfig;

IMPORT AmigaExec, Fmt;

PROCEDURE HostName(): TEXT =
  BEGIN
    RETURN "";
  END HostName;

PROCEDURE HostArchitecture(): TEXT =
  BEGIN
    RETURN "m68k";
  END HostArchitecture;

PROCEDURE OSName(): TEXT =
  BEGIN
    RETURN "AmigaOS";
  END OSName;

PROCEDURE OSVersion(): TEXT =
  VAR version, revision: INTEGER;
  BEGIN
    AmigaExec.SystemVersion(version, revision);
    RETURN Fmt.Int(version) & "." & Fmt.Int(revision);
  END OSVersion;

PROCEDURE UserName(): TEXT =
  BEGIN
    RETURN "";
  END UserName;

PROCEDURE UserHome(): TEXT =
  BEGIN
    RETURN "";
  END UserHome;

BEGIN
END OSConfigAmiga.
