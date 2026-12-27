UNSAFE MODULE ThreadAmiga EXPORTS Thread, ThreadF, RTThread,
    Scheduler, RTOS, RTHooks;

IMPORT Cstdlib, FloatMode, MutexRep, RTHeapRep, RTProcess,
       RTThreadAmigaC;

REVEAL
  T = BRANDED "Thread.T AmigaOS single task" OBJECT END;

  Condition = BRANDED "Thread.Condition AmigaOS single task" OBJECT END;

  MUTEX = MutexRep.Public BRANDED "Mutex AmigaOS single task" OBJECT
    held := FALSE;
  OVERRIDES
    acquire := LockMutex;
    release := UnlockMutex;
  END;

VAR
  mainThread: T;
  alerted := FALSE;
  defaultStackSize: CARDINAL := 0;
  switchDepth := 0;
  heapLockDepth := 0;
  stackUpper: ADDRESS;
  heapState: RTHeapRep.ThreadState;
  floatState: FloatMode.ThreadState;
  handlerStack: ADDRESS;
  raising: RaisingSlot;

PROCEDURE Fork(<*UNUSED*> cl: Closure): T =
  BEGIN
    RTProcess.Crash(NIL, "Thread.Fork is unavailable on AmigaOS");
    RETURN NIL;
  END Fork;

PROCEDURE Join(<*UNUSED*> t: T): REFANY =
  BEGIN
    RTProcess.Crash(NIL, "Thread.Join is unavailable on AmigaOS");
    RETURN NIL;
  END Join;

PROCEDURE Wait(<*UNUSED*> m: Mutex; <*UNUSED*> c: Condition) =
  BEGIN
    RTProcess.Crash(NIL, "Thread.Wait needs another running thread");
  END Wait;

PROCEDURE LockMutex(m: Mutex) =
  BEGIN
    IF m.held THEN
      RTProcess.Crash(NIL, "Recursive mutex acquisition on AmigaOS");
    END;
    m.held := TRUE;
  END LockMutex;

PROCEDURE UnlockMutex(m: Mutex) =
  BEGIN
    IF NOT m.held THEN
      RTProcess.Crash(NIL, "Mutex release without acquisition on AmigaOS");
    END;
    m.held := FALSE;
  END UnlockMutex;

PROCEDURE Acquire(m: Mutex) =
  BEGIN
    m.acquire();
  END Acquire;

PROCEDURE Release(m: Mutex) =
  BEGIN
    m.release();
  END Release;

PROCEDURE Broadcast(<*UNUSED*> c: Condition) =
  BEGIN
  END Broadcast;

PROCEDURE Signal(<*UNUSED*> c: Condition) =
  BEGIN
  END Signal;

PROCEDURE Pause(n: LONGREAL) =
  BEGIN
    IF n > 0.0D0 THEN
      RTProcess.Crash(NIL, "Thread.Pause is unavailable on AmigaOS");
    END;
  END Pause;

PROCEDURE Self(): T =
  BEGIN
    RETURN mainThread;
  END Self;

PROCEDURE Alert(t: T) =
  BEGIN
    IF t # mainThread THEN
      RTProcess.Crash(NIL, "Unknown AmigaOS thread");
    END;
    alerted := TRUE;
  END Alert;

PROCEDURE TestAlert(): BOOLEAN =
  VAR wasAlerted := alerted;
  BEGIN
    alerted := FALSE;
    RETURN wasAlerted;
  END TestAlert;

PROCEDURE AlertWait(m: Mutex; c: Condition) RAISES {Alerted} =
  BEGIN
    IF TestAlert() THEN RAISE Alerted END;
    Wait(m, c);
  END AlertWait;

PROCEDURE AlertJoin(t: T): REFANY RAISES {Alerted} =
  BEGIN
    IF TestAlert() THEN RAISE Alerted END;
    RETURN Join(t);
  END AlertJoin;

PROCEDURE AlertPause(n: LONGREAL) RAISES {Alerted} =
  BEGIN
    IF TestAlert() THEN RAISE Alerted END;
    Pause(n);
  END AlertPause;

PROCEDURE GetDefaultStackSize(): CARDINAL =
  BEGIN
    RETURN defaultStackSize;
  END GetDefaultStackSize;

PROCEDURE MinDefaultStackSize(min: CARDINAL) =
  BEGIN
    defaultStackSize := MAX(defaultStackSize, min);
  END MinDefaultStackSize;

PROCEDURE IncDefaultStackSize(inc: CARDINAL) =
  BEGIN
    INC(defaultStackSize, inc);
  END IncDefaultStackSize;

PROCEDURE MyId(): Id RAISES {} =
  BEGIN
    RETURN 0;
  END MyId;

PROCEDURE Yield() =
  BEGIN
  END Yield;

PROCEDURE DisableSwitching() =
  BEGIN
    INC(switchDepth);
  END DisableSwitching;

PROCEDURE EnableSwitching() =
  BEGIN
    IF switchDepth = 0 THEN
      RTProcess.Crash(NIL, "Unbalanced scheduler critical section");
    END;
    DEC(switchDepth);
  END EnableSwitching;

PROCEDURE LockHeap() =
  BEGIN
    INC(heapLockDepth);
  END LockHeap;

PROCEDURE UnlockHeap() =
  BEGIN
    IF heapLockDepth = 0 THEN
      RTProcess.Crash(NIL, "Unbalanced heap critical section");
    END;
    DEC(heapLockDepth);
  END UnlockHeap;

PROCEDURE BroadcastHeap() =
  BEGIN
  END BroadcastHeap;

PROCEDURE WaitHeap() =
  BEGIN
    RTProcess.Crash(NIL, "Heap wait needs another running thread");
  END WaitHeap;

PROCEDURE MyHeapState(): UNTRACED REF RTHeapRep.ThreadState =
  BEGIN
    RETURN ADR(heapState);
  END MyHeapState;

PROCEDURE SuspendOthers() =
  BEGIN
  END SuspendOthers;

PROCEDURE ResumeOthers() =
  BEGIN
  END ResumeOthers;

PROCEDURE ProcessStacks(p: PROCEDURE (start, limit: ADDRESS)) =
  VAR registers: ARRAY [0..63] OF ADDRESS;
  BEGIN
    RTHeapRep.FlushThreadState(heapState);
    RTThreadAmigaC.SaveRegisters(ADR(registers));
    p(ADR(registers), stackUpper);
    p(ADR(raising), ADR(raising) + ADRSIZE(raising));
  END ProcessStacks;

PROCEDURE ProcessEachStack(p: PROCEDURE (start, limit: ADDRESS)) =
  BEGIN
    ProcessStacks(p);
  END ProcessEachStack;

PROCEDURE MyFPState(): UNTRACED REF FloatMode.ThreadState =
  BEGIN
    RETURN ADR(floatState);
  END MyFPState;

PROCEDURE GetCurrentHandlers(): ADDRESS =
  BEGIN
    RETURN handlerStack;
  END GetCurrentHandlers;

PROCEDURE SetCurrentHandlers(h: ADDRESS) =
  BEGIN
    handlerStack := h;
  END SetCurrentHandlers;

PROCEDURE MyRaising(): UNTRACED REF RaisingSlot =
  BEGIN
    RETURN ADR(raising);
  END MyRaising;

PROCEDURE PushEFrame(frame: ADDRESS) =
  TYPE Frame = UNTRACED REF RECORD next: ADDRESS END;
  VAR f := LOOPHOLE(frame, Frame);
  BEGIN
    f.next := handlerStack;
    handlerStack := f;
  END PushEFrame;

PROCEDURE PopEFrame(frame: ADDRESS) =
  BEGIN
    handlerStack := frame;
  END PopEFrame;

PROCEDURE Init() =
  BEGIN
    stackUpper := RTThreadAmigaC.StackUpper();
    IF stackUpper = NIL THEN Cstdlib.abort() END;
    mainThread := NEW(T);
    FloatMode.InitThread(floatState);
  END Init;

BEGIN
END ThreadAmiga.
