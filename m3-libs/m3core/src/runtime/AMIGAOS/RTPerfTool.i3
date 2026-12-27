INTERFACE RTPerfTool;

TYPE Handle = INTEGER;

PROCEDURE Start(param: TEXT; VAR handle: Handle): BOOLEAN;
PROCEDURE Close(handle: Handle);
PROCEDURE Send(handle: Handle; at: ADDRESS; len: CARDINAL): BOOLEAN;

END RTPerfTool.
