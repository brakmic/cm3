#include <dos/dos.h>
#include <dos/dosextens.h>
#include <exec/memory.h>
#include <proto/dos.h>
#include <proto/exec.h>
#include <string.h>

struct DirectoryIterator
{
    BPTR lock;
    struct FileInfoBlock* info;
    long atEnd;
};

/* The nix13 headers omit this DOS V36 call. Check the library version before
   using its vector so the same executable remains valid on Kickstart 1.3. */
static long ExamineHandleV36(BPTR handle, struct FileInfoBlock* info)
{
    register struct DosLibrary* base __asm("a6") = DOSBase;
    register BPTR file __asm("d1") = handle;
    register struct FileInfoBlock* details __asm("d2") = info;
    register LONG result __asm("d0");

    __asm__ volatile (
        "jsr %/a6@(-390:W)\n"
        : "=d"(result), "+d"(file)
        : "a"(base), "d"(details)
        : "fp0", "fp1", "cc", "memory", "a0", "a1");

    return result;
}

static void ReleaseIterator(struct DirectoryIterator* iterator)
{
    if (iterator == 0)
        return;

    if (iterator->lock != 0)
        UnLock(iterator->lock);
    if (iterator->info != 0)
        FreeMem(iterator->info, sizeof(struct FileInfoBlock));
    FreeMem(iterator, sizeof(struct DirectoryIterator));
}

long AmigaDOSC__OpenRead(const char* path, long* error)
{
    BPTR file = Open(path, MODE_OLDFILE);
    *error = file == 0 ? IoErr() : 0;
    return (long)file;
}

long AmigaDOSC__OpenNew(const char* path, long* error)
{
    BPTR file = Open(path, MODE_NEWFILE);
    *error = file == 0 ? IoErr() : 0;
    return (long)file;
}

long AmigaDOSC__OpenReadWrite(const char* path, long* error)
{
    /* DOS V34 opens MODE_READWRITE exclusively. MODE_OLDFILE preserves
       the contents and allows both reads and writes with shared access. */
    BPTR file = Open(path, MODE_OLDFILE);
    *error = file == 0 ? IoErr() : 0;
    return (long)file;
}

long AmigaDOSC__Read(long handle, void* buffer, long length,
                                 long* error)
{
    long count = Read((BPTR)handle, buffer, length);
    *error = count < 0 ? IoErr() : 0;
    return count;
}

long AmigaDOSC__Write(long handle, const void* buffer, long length,
                                  long* error)
{
    long count = Write((BPTR)handle, (void*)buffer, length);
    *error = count < 0 ? IoErr() : 0;
    return count;
}

static long CheckedSeek(BPTR handle, long offset, long origin, long* error)
{
    long previous = Seek(handle, offset, origin);
    unsigned long version = DOSBase->dl_lib.lib_Version;

    if (version == 36 || version == 37)
    {
        *error = IoErr();
    }
    else
    {
        *error = previous == -1 ? IoErr() : 0;
    }

    return *error == 0 ? previous : -1;
}

long AmigaDOSC__Seek(long handle, long offset, long origin,
                                 long* error)
{
    BPTR file = (BPTR)handle;
    if (CheckedSeek(file, offset, origin, error) == -1)
    {
        return -1;
    }

    return CheckedSeek(file, 0, OFFSET_CURRENT, error);
}

long AmigaDOSC__Close(long handle, long* error)
{
    long result;

    if (DOSBase->dl_lib.lib_Version < 36)
    {
        /* DOS V34 does not define a Close result. */
        Close((BPTR)handle);
        *error = 0;
        return 1;
    }

    result = Close((BPTR)handle);
    *error = result == 0 ? IoErr() : 0;
    return result != 0;
}

long AmigaDOSC__DeleteFile(const char* path, long* error)
{
    long result = DeleteFile(path);
    *error = result == 0 ? IoErr() : 0;
    return result != 0;
}

long AmigaDOSC__CreateDirectory(const char* path, long* error)
{
    BPTR lock = CreateDir(path);
    *error = lock == 0 ? IoErr() : 0;
    if (lock != 0)
        UnLock(lock);
    return lock != 0;
}

long AmigaDOSC__Rename(const char* oldPath, const char* newPath,
                                    long* error)
{
    long result = Rename(oldPath, newPath);
    *error = result == 0 ? IoErr() : 0;
    return result != 0;
}

long AmigaDOSC__Status(const char* path, long* directory,
                                  long* size, long* days, long* minutes,
                                  long* ticks, long* error)
{
    BPTR lock = Lock(path, ACCESS_READ);
    if (lock == 0)
    {
        *error = IoErr();
        return 0;
    }

    struct FileInfoBlock* info = AllocMem(sizeof(struct FileInfoBlock),
                                          MEMF_PUBLIC | MEMF_CLEAR);
    if (info == 0)
    {
        UnLock(lock);
        *error = ERROR_NO_FREE_STORE;
        return 0;
    }

    long result = Examine(lock, info);
    *error = result == 0 ? IoErr() : 0;
    UnLock(lock);
    if (result == 0)
    {
        FreeMem(info, sizeof(struct FileInfoBlock));
        return 0;
    }

    *directory = info->fib_DirEntryType > 0;
    *size = info->fib_Size;
    *days = info->fib_Date.ds_Days;
    *minutes = info->fib_Date.ds_Minute;
    *ticks = info->fib_Date.ds_Tick;
    FreeMem(info, sizeof(struct FileInfoBlock));
    return 1;
}

long AmigaDOSC__StatusHandle(long handle, long* directory,
                            long* size, long* days, long* minutes,
                            long* ticks, long* error)
{
    struct FileInfoBlock* info;
    long result;

    if (DOSBase->dl_lib.lib_Version < 36)
    {
        *error = 0;
        return -1;
    }

    if (handle == 0 ||
        ((struct FileHandle*)BADDR((BPTR)handle))->fh_Type == 0)
    {
        *error = ERROR_INVALID_LOCK;
        return 0;
    }

    info = AllocMem(sizeof(struct FileInfoBlock), MEMF_PUBLIC | MEMF_CLEAR);
    if (info == 0)
    {
        *error = ERROR_NO_FREE_STORE;
        return 0;
    }

    result = ExamineHandleV36((BPTR)handle, info);
    *error = result == 0 ? IoErr() : 0;
    if (result != 0)
    {
        *directory = info->fib_DirEntryType > 0;
        *size = info->fib_Size;
        *days = info->fib_Date.ds_Days;
        *minutes = info->fib_Date.ds_Minute;
        *ticks = info->fib_Date.ds_Tick;
    }

    FreeMem(info, sizeof(struct FileInfoBlock));
    return result != 0;
}

void* AmigaDOSC__OpenIterator(const char* path, long* error)
{
    struct DirectoryIterator* iterator = AllocMem(
        sizeof(struct DirectoryIterator), MEMF_PUBLIC | MEMF_CLEAR);
    if (iterator == 0)
    {
        *error = ERROR_NO_FREE_STORE;
        return 0;
    }

    iterator->info = AllocMem(sizeof(struct FileInfoBlock),
                              MEMF_PUBLIC | MEMF_CLEAR);
    if (iterator->info == 0)
    {
        *error = ERROR_NO_FREE_STORE;
        ReleaseIterator(iterator);
        return 0;
    }

    iterator->lock = Lock(path, ACCESS_READ);
    if (iterator->lock == 0)
    {
        *error = IoErr();
        ReleaseIterator(iterator);
        return 0;
    }

    if (Examine(iterator->lock, iterator->info) == 0)
    {
        *error = IoErr();
        ReleaseIterator(iterator);
        return 0;
    }

    if (iterator->info->fib_DirEntryType <= 0)
    {
        *error = ERROR_OBJECT_WRONG_TYPE;
        ReleaseIterator(iterator);
        return 0;
    }

    *error = 0;
    return iterator;
}

long AmigaDOSC__NextIterator(void* handle, char** name,
                            long* directory, long* size, long* days,
                            long* minutes, long* ticks, long* error)
{
    struct DirectoryIterator* iterator = handle;
    if (iterator->atEnd)
    {
        *error = 0;
        return 0;
    }

    if (ExNext(iterator->lock, iterator->info) == 0)
    {
        *error = IoErr();
        if (*error == ERROR_NO_MORE_ENTRIES)
        {
            iterator->atEnd = 1;
            *error = 0;
            return 0;
        }
        return -1;
    }

    *name = iterator->info->fib_FileName;
    *directory = iterator->info->fib_DirEntryType > 0;
    *size = iterator->info->fib_Size;
    *days = iterator->info->fib_Date.ds_Days;
    *minutes = iterator->info->fib_Date.ds_Minute;
    *ticks = iterator->info->fib_Date.ds_Tick;
    *error = 0;
    return 1;
}

void AmigaDOSC__CloseIterator(void* iterator)
{
    ReleaseIterator(iterator);
}

long AmigaDOSC__GetWorkingDirectory(char* path, long capacity, long* error)
{
    BPTR lock = Lock("", ACCESS_READ);
    struct FileInfoBlock* info;
    long length = 0;
    long result = 0;

    if (lock == 0)
    {
        *error = IoErr();
        return 0;
    }

    info = AllocMem(sizeof(struct FileInfoBlock), MEMF_PUBLIC | MEMF_CLEAR);
    if (info == 0)
    {
        *error = ERROR_NO_FREE_STORE;
        UnLock(lock);
        return 0;
    }

    while (lock != 0)
    {
        BPTR parent;
        long previousError;
        long parentError;
        long nameLength;
        long separatorLength;

        if (Examine(lock, info) == 0)
        {
            *error = IoErr();
            break;
        }

        previousError = IoErr();
        parent = ParentDir(lock);
        parentError = parent == 0 ? IoErr() : 0;
        /* Some handlers leave an earlier IoErr value when the root has no parent. */
        if (parent == 0 && parentError != 0 && parentError != previousError)
        {
            *error = parentError;
            break;
        }

        nameLength = (long)strlen(info->fib_FileName);
        separatorLength = length != 0 || parent == 0 ? 1 : 0;
        if (nameLength + separatorLength + length + 1 > capacity)
        {
            *error = ERROR_LINE_TOO_LONG;
            if (parent != 0)
                UnLock(parent);
            break;
        }

        if (length == 0)
        {
            memcpy(path, info->fib_FileName, nameLength);
            length = nameLength;
            if (parent == 0)
                path[length++] = ':';
            path[length] = '\0';
        }
        else
        {
            memmove(path + nameLength + 1, path, length + 1);
            memcpy(path, info->fib_FileName, nameLength);
            path[nameLength] = parent == 0 ? ':' : '/';
            length += nameLength + 1;
        }

        UnLock(lock);
        lock = parent;
    }

    if (lock == 0)
    {
        *error = 0;
        result = 1;
    }
    else
    {
        UnLock(lock);
    }

    FreeMem(info, sizeof(struct FileInfoBlock));
    return result;
}

long AmigaDOSC__SetWorkingDirectory(const char* path, long* error)
{
    BPTR lock = Lock(path, ACCESS_READ);
    struct FileInfoBlock* info;
    BPTR previous;

    if (lock == 0)
    {
        *error = IoErr();
        return 0;
    }

    info = AllocMem(sizeof(struct FileInfoBlock), MEMF_PUBLIC | MEMF_CLEAR);
    if (info == 0)
    {
        *error = ERROR_NO_FREE_STORE;
        UnLock(lock);
        return 0;
    }

    if (Examine(lock, info) == 0)
    {
        *error = IoErr();
        FreeMem(info, sizeof(struct FileInfoBlock));
        UnLock(lock);
        return 0;
    }

    if (info->fib_DirEntryType <= 0)
    {
        *error = ERROR_OBJECT_WRONG_TYPE;
        FreeMem(info, sizeof(struct FileInfoBlock));
        UnLock(lock);
        return 0;
    }

    FreeMem(info, sizeof(struct FileInfoBlock));
    previous = CurrentDir(lock);
    if (previous != 0)
        UnLock(previous);
    *error = 0;
    return 1;
}

long AmigaDOSC__Input()
{
    return (long)Input();
}

long AmigaDOSC__Output()
{
    return (long)Output();
}
