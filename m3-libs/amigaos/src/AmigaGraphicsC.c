#include <graphics/gfxbase.h>
#include <graphics/rastport.h>

/* Use the graphics library supplied by each call. */
#define __NOLIBBASE__
#define GRAPHICS_BASE_NAME graphicsBase
#include <proto/graphics.h>

long AmigaGraphicsC__DrawText(
    struct GfxBase* base, struct RastPort* rastPort,
    const char* text, long length, long x, long y, long pen)
{
    struct GfxBase* graphicsBase = base;

    if (base == 0 || rastPort == 0 || text == 0 ||
        length < 0 || length > 32767 ||
        x < 0 || x > 32767 || y < 0 || y > 32767 ||
        pen < 0 || pen > 255)
        return 0;

    SetAPen(rastPort, pen);
    Move(rastPort, x, y);
    Text(rastPort, (char*)text, length);
    return 1;
}

long AmigaGraphicsC__DrawLine(
    struct GfxBase* base, struct RastPort* rastPort,
    long x1, long y1, long x2, long y2, long pen)
{
    struct GfxBase* graphicsBase = base;

    if (base == 0 || rastPort == 0 ||
        x1 < 0 || x1 > 32767 || y1 < 0 || y1 > 32767 ||
        x2 < 0 || x2 > 32767 || y2 < 0 || y2 > 32767 ||
        pen < 0 || pen > 255)
        return 0;

    SetAPen(rastPort, pen);
    Move(rastPort, x1, y1);
    Draw(rastPort, x2, y2);
    return 1;
}
