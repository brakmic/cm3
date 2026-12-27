UNSAFE MODULE AbiSmoke;

IMPORT AbiExternal;

TYPE
  Layout = RECORD
    tag: CHAR;
    value: INTEGER;
    wide: LONGINT;
    pointer: ADDRESS;
  END;

  Packed = RECORD
    first: BITS 3 FOR [0..7];
    second: BITS 5 FOR [0..31];
    value: INTEGER;
  END;

VAR data: Layout;
    packed: Packed;
    echoResult: INTEGER;

BEGIN
  data.tag := 'A';
  data.value := 42;
  packed.first := 5;
  packed.second := 17;
  packed.value := 7;
  echoResult := AbiExternal.Echo(data.value, 7L, ADR(data));
END AbiSmoke.
