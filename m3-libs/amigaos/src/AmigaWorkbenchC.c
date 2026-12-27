#include <dos/dos.h>
#include <workbench/startup.h>
#include <workbench/workbench.h>
#include <string.h>

#include <proto/dos.h>
#include <proto/exec.h>

/* Use a local icon library handle so callers do not depend on IconBase. */
#define __NOLIBBASE__
#define ICON_BASE_NAME iconBase
#include <proto/icon.h>

static long CopyString(const char* source, char* output, long capacity)
{
    size_t length;

    if (source == 0 || output == 0 || capacity < 1)
        return 0;

    length = strlen(source);
    if (length >= (size_t)capacity)
        return 0;

    memcpy(output, source, length + 1);
    return 1;
}

static const struct WBArg* ProgramArgument(const struct WBStartup* startup)
{
    if (startup == 0 || startup->sm_NumArgs < 1 ||
        startup->sm_ArgList == 0 || startup->sm_ArgList[0].wa_Name == 0)
        return 0;

    return &startup->sm_ArgList[0];
}

long AmigaWorkbenchC__CopyProgramName(const struct WBStartup* startup,
                                      char* output, long capacity)
{
    const struct WBArg* program = ProgramArgument(startup);

    if (program == 0)
        return 0;

    return CopyString(program->wa_Name, output, capacity);
}

long AmigaWorkbenchC__ProjectCount(const struct WBStartup* startup)
{
    if (ProgramArgument(startup) == 0 || startup->sm_NumArgs < 2)
        return 0;

    return startup->sm_NumArgs - 1;
}

long AmigaWorkbenchC__CopyProjectName(const struct WBStartup* startup,
                                      long index, char* output,
                                      long capacity)
{
    if (index < 0 || index >= AmigaWorkbenchC__ProjectCount(startup))
        return 0;

    return CopyString(startup->sm_ArgList[index + 1].wa_Name,
                      output, capacity);
}

long AmigaWorkbenchC__OpenProjectRead(const struct WBStartup* startup,
                                      long index, long* error)
{
    const struct WBArg* project;
    BPTR previousDirectory = 0;
    BPTR file;

    if (error == 0)
        return 0;

    *error = 0;
    if (index < 0 || index >= AmigaWorkbenchC__ProjectCount(startup))
        return 0;

    project = &startup->sm_ArgList[index + 1];
    if (project->wa_Name == 0)
        return 0;

    /* Workbench owns the project lock. Restore the caller's directory and
       leave the borrowed lock in place after opening the file. */
    if (project->wa_Lock != 0)
        previousDirectory = CurrentDir(project->wa_Lock);
    file = Open(project->wa_Name, MODE_OLDFILE);
    *error = file == 0 ? IoErr() : 0;
    if (project->wa_Lock != 0)
        CurrentDir(previousDirectory);

    return (long)file;
}

long AmigaWorkbenchC__CopyToolType(const struct WBStartup* startup,
                                   const char* name, char* output,
                                   long capacity)
{
    const struct WBArg* program = ProgramArgument(startup);
    struct Library* iconBase;
    struct DiskObject* icon;
    BPTR previousDirectory;
    UBYTE* value;
    long copied = 0;

    if (program == 0 || name == 0 || name[0] == '\0' ||
        output == 0 || capacity < 1)
        return 0;

    iconBase = OpenLibrary("icon.library", 33);
    if (iconBase == 0)
        return 0;

    /* A project icon can pass an absolute Default Tool name with no lock.
       Change directories only when Workbench supplies a lock to use. */
    previousDirectory = 0;
    if (program->wa_Lock != 0)
        previousDirectory = CurrentDir(program->wa_Lock);
    icon = GetDiskObject(program->wa_Name);
    if (icon != 0)
    {
        if (icon->do_ToolTypes != 0)
        {
            value = FindToolType((CONST_STRPTR*)icon->do_ToolTypes, name);
            copied = CopyString((const char*)value, output, capacity);
        }
        FreeDiskObject(icon);
    }
    if (program->wa_Lock != 0)
        CurrentDir(previousDirectory);
    CloseLibrary(iconBase);
    return copied;
}
