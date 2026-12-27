UNSAFE INTERFACE AmigaAudio;

TYPE Channel = ADDRESS;

PROCEDURE OpenChannel(VAR error: INTEGER): Channel;
(* Opens audio.device and allocates one available hardware channel at the
   lowest priority. It returns NIL on failure and sets error to the device
   result or a local setup error. No sound is played by this call. *)

PROCEDURE ChannelMask(channel: Channel): INTEGER;
(* Returns the allocated channel bit mask, or zero for NIL. *)

PROCEDURE PlaySample(
    channel: Channel;
    READONLY samples: ARRAY OF CHAR;
    period, volume, cycles: INTEGER;
    VAR error: INTEGER): BOOLEAN;
(* Plays signed 8-bit PCM on the allocated channel and waits for completion.
   The sample length must be even and at most 128 KiB. Period is in hardware
   clock ticks, volume is 0 through 64, and cycles is a positive repeat count.
   The sample is copied into Chip RAM before playback. The call returns FALSE
   and sets error if the request cannot complete. *)

PROCEDURE CloseChannel(VAR channel: Channel);
(* Releases the channel, closes audio.device, and sets channel to NIL. *)

END AmigaAudio.
