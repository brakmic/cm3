#include <devices/audio.h>
#include <exec/memory.h>
#include <exec/nodes.h>
#include <exec/ports.h>
#include <inline/alib.h>
#include <proto/exec.h>

struct CM3AudioChannel
{
    struct MsgPort* replyPort;
    struct IOAudio* request;
    BYTE signalBit;
    UBYTE preferences[4];
    long opened;
};

static void ReleaseChannel(struct CM3AudioChannel* channel)
{
    if (channel == 0)
        return;

    if (channel->opened)
    {
        CloseDevice((struct IORequest*)channel->request);
        channel->opened = 0;
    }
    if (channel->replyPort != 0)
    {
        while (GetMsg(channel->replyPort) != 0)
        {
        }
    }
    if (channel->request != 0)
        FreeMem(channel->request, sizeof(*channel->request));
    if (channel->replyPort != 0)
        FreeMem(channel->replyPort, sizeof(*channel->replyPort));
    if (channel->signalBit >= 0)
        FreeSignal(channel->signalBit);
    FreeMem(channel, sizeof(*channel));
}

struct CM3AudioChannel* AmigaAudioC__OpenChannel(long* error)
{
    struct CM3AudioChannel* channel;
    struct List* messages;
    long deviceError;

    if (error == 0)
        return 0;
    *error = 0;

    channel = AllocMem(sizeof(*channel), MEMF_PUBLIC | MEMF_CLEAR);
    if (channel == 0)
    {
        *error = -100;
        return 0;
    }
    channel->signalBit = -1;

    channel->signalBit = AllocSignal(-1);
    if (channel->signalBit < 0)
    {
        *error = -101;
        ReleaseChannel(channel);
        return 0;
    }

    channel->replyPort = AllocMem(sizeof(*channel->replyPort),
                                  MEMF_PUBLIC | MEMF_CLEAR);
    if (channel->replyPort == 0)
    {
        *error = -100;
        ReleaseChannel(channel);
        return 0;
    }
    channel->replyPort->mp_Node.ln_Type = NT_MSGPORT;
    channel->replyPort->mp_Flags = PA_SIGNAL;
    channel->replyPort->mp_SigBit = channel->signalBit;
    channel->replyPort->mp_SigTask = FindTask(0);

    messages = &channel->replyPort->mp_MsgList;
    messages->lh_Head = (struct Node*)&messages->lh_Tail;
    messages->lh_Tail = 0;
    messages->lh_TailPred = (struct Node*)&messages->lh_Head;

    channel->request = AllocMem(sizeof(*channel->request),
                                MEMF_PUBLIC | MEMF_CLEAR);
    if (channel->request == 0)
    {
        *error = -100;
        ReleaseChannel(channel);
        return 0;
    }

    channel->preferences[0] = 1;
    channel->preferences[1] = 8;
    channel->preferences[2] = 2;
    channel->preferences[3] = 4;
    channel->request->ioa_Request.io_Message.mn_ReplyPort =
        channel->replyPort;
    channel->request->ioa_Request.io_Message.mn_Length =
        sizeof(*channel->request);
    channel->request->ioa_Request.io_Message.mn_Node.ln_Pri = -128;
    channel->request->ioa_Request.io_Flags = ADIOF_NOWAIT;
    channel->request->ioa_Data = channel->preferences;
    channel->request->ioa_Length = sizeof(channel->preferences);

    deviceError = OpenDevice(AUDIONAME, 0,
                             (struct IORequest*)channel->request, 0);
    if (deviceError != 0)
    {
        *error = deviceError;
        ReleaseChannel(channel);
        return 0;
    }
    channel->opened = 1;
    if (((ULONG)channel->request->ioa_Request.io_Unit & 15) == 0)
    {
        *error = -102;
        ReleaseChannel(channel);
        return 0;
    }

    return channel;
}

long AmigaAudioC__ChannelMask(const struct CM3AudioChannel* channel)
{
    if (channel == 0 || !channel->opened)
        return 0;
    return (ULONG)channel->request->ioa_Request.io_Unit & 15;
}

long AmigaAudioC__PlaySample(struct CM3AudioChannel* channel,
                             const UBYTE* samples,
                             long length,
                             long period,
                             long volume,
                             long cycles,
                             long* error)
{
    UBYTE* chipSamples;
    struct Message* reply;

    if (error == 0)
        return 0;
    *error = 0;

    if (channel == 0 || !channel->opened || samples == 0 ||
        length <= 0 || length > 131072 || (length & 1) != 0 ||
        period <= 0 || period > 65535 ||
        volume < 0 || volume > 64 || cycles <= 0 || cycles > 65535)
    {
        *error = -103;
        return 0;
    }

    chipSamples = AllocMem((ULONG)length, MEMF_CHIP);
    if (chipSamples == 0)
    {
        *error = -104;
        return 0;
    }
    CopyMem((APTR)samples, chipSamples, (ULONG)length);

    channel->request->ioa_Request.io_Command = CMD_WRITE;
    channel->request->ioa_Request.io_Flags = ADIOF_PERVOL;
    channel->request->ioa_Data = chipSamples;
    channel->request->ioa_Length = (ULONG)length;
    channel->request->ioa_Period = (UWORD)period;
    channel->request->ioa_Volume = (UWORD)volume;
    channel->request->ioa_Cycles = (UWORD)cycles;

    BeginIO((struct IORequest*)channel->request);
    do
    {
        WaitPort(channel->replyPort);
        reply = GetMsg(channel->replyPort);
    } while (reply != &channel->request->ioa_Request.io_Message);

    *error = channel->request->ioa_Request.io_Error;
    FreeMem(chipSamples, (ULONG)length);
    return *error == 0;
}

void AmigaAudioC__CloseChannel(struct CM3AudioChannel* channel)
{
    ReleaseChannel(channel);
}
