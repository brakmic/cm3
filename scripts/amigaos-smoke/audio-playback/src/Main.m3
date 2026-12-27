UNSAFE MODULE Main;

IMPORT AmigaAudio, RTIO, RTProcess;

CONST
  Marker = "CM3 audio playback v1";
  WaveBytes = ARRAY [0..15] OF INTEGER {
      0, 24, 45, 58, 63, 58, 45, 24,
      0, 232, 211, 198, 193, 198, 211, 232
  };

VAR
  channel: AmigaAudio.Channel := NIL;
  samples: ARRAY [0..15] OF CHAR;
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

  FOR index := FIRST(samples) TO LAST(samples) DO
    samples[index] := VAL(WaveBytes[index], CHAR);
  END;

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
  RTIO.PutText(Marker & " playing a short tone\n");
  RTIO.Flush();

  IF NOT AmigaAudio.PlaySample(channel, samples, 428, 32, 500, error) THEN
    Fail("PlaySample");
  END;
  RTIO.PutText(Marker & " write completed\n");

  AmigaAudio.CloseChannel(channel);
  IF channel # NIL THEN
    Fail("CloseChannel");
  END;

  RTIO.PutText(Marker & " passed\n");
  RTIO.Flush();
END Main.
