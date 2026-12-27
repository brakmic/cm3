<*EXTERNAL*> UNSAFE INTERFACE AmigaMathC;

<*EXTERNAL "AmigaMathC__OpenTranscendental"*>
PROCEDURE OpenTranscendental(): ADDRESS;

<*EXTERNAL "AmigaMathC__SquareRoot"*>
PROCEDURE SquareRoot(
    library: ADDRESS;
    value: LONGREAL;
    VAR result: LONGREAL): INTEGER;

<*EXTERNAL "AmigaMathC__Sine"*>
PROCEDURE Sine(
    library: ADDRESS;
    value: LONGREAL;
    VAR result: LONGREAL): INTEGER;

<*EXTERNAL "AmigaMathC__CloseTranscendental"*>
PROCEDURE CloseTranscendental(library: ADDRESS);

END AmigaMathC.
