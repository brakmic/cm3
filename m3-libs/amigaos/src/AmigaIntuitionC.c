#include <exec/memory.h>
#include <intuition/intuition.h>
#include <proto/exec.h>
#include <string.h>

/* Bind each Intuition call to the library supplied by the caller. */
#define __NOLIBBASE__
#define INTUITION_BASE_NAME intuitionBase
#include <proto/intuition.h>

struct CM3Window
{
    struct IntuitionBase* base;
    struct Window* native;
    char* title;
    unsigned long titleSize;
};

struct CM3Window* AmigaIntuitionC__OpenWindow(
    struct IntuitionBase* base, const char* title,
    long left, long top, long width, long height, long mouseButtons,
    long keyboard)
{
    struct CM3Window* handle;
    struct NewWindow settings;
    unsigned long titleSize;

    if (base == 0 || title == 0 ||
        left < 0 || left > 32767 || top < 0 || top > 32767 ||
        width <= 0 || width > 32767 || height <= 0 || height > 32767)
        return 0;

    titleSize = strlen(title) + 1;
    handle = AllocMem(sizeof(*handle), MEMF_PUBLIC | MEMF_CLEAR);
    if (handle == 0)
        return 0;

    handle->title = AllocMem(titleSize, MEMF_PUBLIC);
    if (handle->title == 0)
    {
        FreeMem(handle, sizeof(*handle));
        return 0;
    }
    memcpy(handle->title, title, titleSize);
    handle->titleSize = titleSize;
    handle->base = base;

    memset(&settings, 0, sizeof(settings));
    settings.LeftEdge = left;
    settings.TopEdge = top;
    settings.Width = width;
    settings.Height = height;
    settings.DetailPen = (UBYTE)-1;
    settings.BlockPen = (UBYTE)-1;
    settings.IDCMPFlags = IDCMP_CLOSEWINDOW;
    if (mouseButtons != 0)
        settings.IDCMPFlags |= IDCMP_MOUSEBUTTONS;
    if (keyboard != 0)
        settings.IDCMPFlags |= IDCMP_VANILLAKEY;
    settings.Flags = WFLG_DRAGBAR | WFLG_DEPTHGADGET |
                     WFLG_CLOSEGADGET | WFLG_ACTIVATE |
                     WFLG_SMART_REFRESH;
    settings.Title = handle->title;
    settings.Type = WBENCHSCREEN;

    {
        struct IntuitionBase* intuitionBase = base;
        handle->native = OpenWindow(&settings);
    }
    if (handle->native == 0)
    {
        FreeMem(handle->title, handle->titleSize);
        FreeMem(handle, sizeof(*handle));
        return 0;
    }
    return handle;
}

long AmigaIntuitionC__WaitForClose(struct CM3Window* handle)
{
    struct MsgPort* port;
    struct IntuiMessage* message;
    unsigned long eventClass;

    if (handle == 0 || handle->native == 0)
        return 0;
    port = handle->native->UserPort;
    if (port == 0)
        return 0;

    for (;;)
    {
        WaitPort(port);
        while ((message = (struct IntuiMessage*)GetMsg(port)) != 0)
        {
            eventClass = message->Class;
            ReplyMsg((struct Message*)message);
            if (eventClass == IDCMP_CLOSEWINDOW)
                return 1;
        }
    }
}

long AmigaIntuitionC__WaitForEvent(struct CM3Window* handle,
                                   long* x, long* y)
{
    struct MsgPort* port;
    struct IntuiMessage* message;
    unsigned long eventClass;
    unsigned short eventCode;
    long mouseX;
    long mouseY;

    if (x == 0 || y == 0)
        return 0;
    *x = 0;
    *y = 0;
    if (handle == 0 || handle->native == 0)
        return 0;
    port = handle->native->UserPort;
    if (port == 0)
        return 0;

    for (;;)
    {
        WaitPort(port);
        while ((message = (struct IntuiMessage*)GetMsg(port)) != 0)
        {
            eventClass = message->Class;
            eventCode = message->Code;
            mouseX = message->MouseX;
            mouseY = message->MouseY;
            ReplyMsg((struct Message*)message);

            if (eventClass == IDCMP_CLOSEWINDOW)
                return 1;
            if (eventClass == IDCMP_MOUSEBUTTONS &&
                eventCode == SELECTDOWN)
            {
                *x = mouseX;
                *y = mouseY;
                return 2;
            }
        }
    }
}

long AmigaIntuitionC__WaitForKeyboardEvent(struct CM3Window* handle,
                                           long* code)
{
    struct MsgPort* port;
    struct IntuiMessage* message;
    unsigned long eventClass;
    unsigned short eventCode;

    if (code == 0)
        return 0;
    *code = 0;
    if (handle == 0 || handle->native == 0)
        return 0;
    port = handle->native->UserPort;
    if (port == 0)
        return 0;

    for (;;)
    {
        WaitPort(port);
        while ((message = (struct IntuiMessage*)GetMsg(port)) != 0)
        {
            eventClass = message->Class;
            eventCode = message->Code;
            ReplyMsg((struct Message*)message);

            if (eventClass == IDCMP_CLOSEWINDOW)
                return 1;
            if (eventClass == IDCMP_VANILLAKEY && eventCode <= 255)
            {
                *code = eventCode;
                return 3;
            }
        }
    }
}

struct RastPort* AmigaIntuitionC__GetRastPort(struct CM3Window* handle)
{
    if (handle == 0 || handle->native == 0)
        return 0;
    return handle->native->RPort;
}

void AmigaIntuitionC__CloseWindow(struct CM3Window* handle)
{
    struct IntuitionBase* intuitionBase;

    if (handle == 0)
        return;
    intuitionBase = handle->base;
    if (handle->native != 0)
        CloseWindow(handle->native);
    FreeMem(handle->title, handle->titleSize);
    FreeMem(handle, sizeof(*handle));
}
