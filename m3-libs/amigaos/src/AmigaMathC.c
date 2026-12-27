#include <proto/exec.h>

/* Bind math calls to the library handle supplied by the caller. */
#define __NOLIBBASE__
#define MATHIEEEDOUBTRANS_BASE_NAME mathBase
#include <proto/mathieeedoubtrans.h>

struct MathIEEEBase* AmigaMathC__OpenTranscendental(void)
{
    return (struct MathIEEEBase*)OpenLibrary(
        "mathieeedoubtrans.library", 34);
}

long AmigaMathC__SquareRoot(struct MathIEEEBase* mathBase,
                            double value,
                            double* result)
{
    if (mathBase == 0 || result == 0)
        return 0;
    *result = IEEEDPSqrt(value);
    return 1;
}

long AmigaMathC__Sine(struct MathIEEEBase* mathBase,
                      double value,
                      double* result)
{
    if (mathBase == 0 || result == 0)
        return 0;
    *result = IEEEDPSin(value);
    return 1;
}

void AmigaMathC__CloseTranscendental(struct MathIEEEBase* mathBase)
{
    if (mathBase != 0)
        CloseLibrary((struct Library*)mathBase);
}
