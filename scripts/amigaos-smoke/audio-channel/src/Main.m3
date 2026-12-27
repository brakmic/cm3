UNSAFE MODULE Main;

IMPORT AmigaAudio, RTIO, RTProcess;

CONST Marker = "CM3 audio channel control v1";

VAR
  channel: AmigaAudio.Channel := NIL;
  error := 0;
  mask := 0;

PROCEDURE Fail(reason: TEXT) =
  BEGIN
    AmigaAudio.CloseChannel(channel);
    RTIO.PutText(Marker & " failed at " & reason & " error ");
    RTIO.PutInt(error);
    RTIO.PutText("\n");
    RTIO.Flush();
    RTProcess.Exit(1);
  END Fail;

BEGIN
  RTIO.PutText(Marker & " starting\n");
  RTIO.Flush();

  channel := AmigaAudio.OpenChannel(error);
  IF channel = NIL THEN
    Fail("OpenChannel");
  END;

  mask := AmigaAudio.ChannelMask(channel);
  IF mask # 1 AND mask # 2 AND mask # 4 AND mask # 8 THEN
    Fail("ChannelMask");
  END;
  RTIO.PutText(Marker & " allocated mask ");
  RTIO.PutInt(mask);
  RTIO.PutText("\n");

  AmigaAudio.CloseChannel(channel);
  IF channel # NIL THEN
    Fail("CloseChannel");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
