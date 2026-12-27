UNSAFE MODULE AmigaAudio;

IMPORT AmigaAudioC;

PROCEDURE OpenChannel(VAR error: INTEGER): Channel =
  BEGIN
    RETURN AmigaAudioC.OpenChannel(error);
  END OpenChannel;

PROCEDURE ChannelMask(channel: Channel): INTEGER =
  BEGIN
    IF channel = NIL THEN
      RETURN 0;
    END;
    RETURN AmigaAudioC.ChannelMask(channel);
  END ChannelMask;

PROCEDURE PlaySample(
    channel: Channel;
    READONLY samples: ARRAY OF CHAR;
    period, volume, cycles: INTEGER;
    VAR error: INTEGER): BOOLEAN =
  BEGIN
    error := 0;
    IF NUMBER(samples) = 0 THEN
      error := -103;
      RETURN FALSE;
    END;
    RETURN AmigaAudioC.PlaySample(
        channel, ADR(samples[0]), NUMBER(samples), period, volume, cycles,
        error) # 0;
  END PlaySample;

PROCEDURE CloseChannel(VAR channel: Channel) =
  BEGIN
    IF channel # NIL THEN
      AmigaAudioC.CloseChannel(channel);
      channel := NIL;
    END;
  END CloseChannel;

BEGIN
END AmigaAudio.
