<*EXTERNAL*> UNSAFE INTERFACE AmigaAudioC;

<*EXTERNAL "AmigaAudioC__OpenChannel"*>
PROCEDURE OpenChannel(VAR error: INTEGER): ADDRESS;

<*EXTERNAL "AmigaAudioC__ChannelMask"*>
PROCEDURE ChannelMask(channel: ADDRESS): INTEGER;

<*EXTERNAL "AmigaAudioC__PlaySample"*>
PROCEDURE PlaySample(
    channel, samples: ADDRESS;
    length, period, volume, cycles: INTEGER;
    VAR error: INTEGER): INTEGER;

<*EXTERNAL "AmigaAudioC__CloseChannel"*>
PROCEDURE CloseChannel(channel: ADDRESS);

END AmigaAudioC.
