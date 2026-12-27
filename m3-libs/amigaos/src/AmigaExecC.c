#include <exec/execbase.h>
#include <exec/libraries.h>
#include <exec/memory.h>
#include <proto/exec.h>

struct Library* AmigaExecC__OpenLibrary(
    const char* name, long minimumVersion)
{
    return OpenLibrary(name, (unsigned long)minimumVersion);
}

void AmigaExecC__CloseLibrary(struct Library* library)
{
    CloseLibrary(library);
}

struct Task* AmigaExecC__CurrentTask()
{
    return FindTask(0);
}

void AmigaExecC__SystemVersion(long* version, long* revision)
{
    *version = SysBase->LibNode.lib_Version;
    *revision = SysBase->LibNode.lib_Revision;
}

long AmigaExecC__AvailableMemory(long kind, long largest)
{
    unsigned long requirements;

    switch (kind)
    {
        case 0:
            requirements = MEMF_ANY;
            break;
        case 1:
            requirements = MEMF_CHIP;
            break;
        case 2:
            requirements = MEMF_FAST;
            break;
        default:
            return -1;
    }

    if (largest != 0)
        requirements |= MEMF_LARGEST;

    return (long)AvailMem(requirements);
}
