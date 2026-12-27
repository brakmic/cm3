<*EXTERNAL*> UNSAFE INTERFACE AmigaWorkbenchC;

IMPORT Ctypes;

<*EXTERNAL "AmigaWorkbenchC__CopyProgramName"*>
PROCEDURE CopyProgramName(startup, output: ADDRESS;
                          capacity: INTEGER): INTEGER;

<*EXTERNAL "AmigaWorkbenchC__CopyToolType"*>
PROCEDURE CopyToolType(startup: ADDRESS; name: Ctypes.char_star;
                       output: ADDRESS; capacity: INTEGER): INTEGER;

<*EXTERNAL "AmigaWorkbenchC__ProjectCount"*>
PROCEDURE ProjectCount(startup: ADDRESS): INTEGER;

<*EXTERNAL "AmigaWorkbenchC__CopyProjectName"*>
PROCEDURE CopyProjectName(startup: ADDRESS; index: INTEGER;
                          output: ADDRESS; capacity: INTEGER): INTEGER;

<*EXTERNAL "AmigaWorkbenchC__OpenProjectRead"*>
PROCEDURE OpenProjectRead(startup: ADDRESS; index: INTEGER;
                          VAR error: INTEGER): INTEGER;

END AmigaWorkbenchC.
