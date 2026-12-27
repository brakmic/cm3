#include <dos/dos.h>
#include <proto/dos.h>
#include <stdio.h>
#include <string.h>

int main(void)
{
    const char* temporaryPath = "RAM:cm3-rename-probe-temp";
    const char* targetPath = "RAM:cm3-rename-probe-target";
    const char* content = "CM3";
    BPTR file;
    BPTR reopened;
    LONG renamed;
    LONG error;
    char readback[4] = {0, 0, 0, 0};
    BPTR existing;

    printf("CM3 DOS rename control v1 starting\n");
    existing = Lock(temporaryPath, ACCESS_READ);
    if (existing != 0)
    {
        UnLock(existing);
        printf("temporary probe path already exists\n");
        return 1;
    }
    existing = Lock(targetPath, ACCESS_READ);
    if (existing != 0)
    {
        UnLock(existing);
        printf("target probe path already exists\n");
        return 1;
    }

    file = Open(temporaryPath, MODE_NEWFILE);
    if (file == 0)
    {
        printf("open temporary failed: %ld\n", IoErr());
        return 1;
    }

    if (Write(file, (APTR)content, 3) != 3)
    {
        printf("write temporary failed: %ld\n", IoErr());
        Close(file);
        return 1;
    }

    renamed = Rename(temporaryPath, targetPath);
    error = renamed ? 0 : IoErr();
    printf("rename while open: %ld, error: %ld\n", renamed, error);

    Close(file);

    if (!renamed)
    {
        renamed = Rename(temporaryPath, targetPath);
        error = renamed ? 0 : IoErr();
        printf("rename after close: %ld, error: %ld\n", renamed, error);
    }

    if (!renamed)
    {
        DeleteFile(temporaryPath);
        return 1;
    }

    reopened = Open(targetPath, MODE_OLDFILE);
    if (reopened == 0)
    {
        printf("reopen target failed: %ld\n", IoErr());
        return 1;
    }

    if (Read(reopened, readback, 3) != 3 || memcmp(readback, content, 3) != 0)
    {
        printf("target content mismatch\n");
        Close(reopened);
        return 1;
    }

    Close(reopened);
    file = Open(temporaryPath, MODE_NEWFILE);
    if (file == 0 || Write(file, (APTR)"NEW", 3) != 3)
    {
        printf("second temporary file failed: %ld\n", IoErr());
        return 1;
    }
    Close(file);

    renamed = Rename(temporaryPath, targetPath);
    error = renamed ? 0 : IoErr();
    printf("rename over existing: %ld, error: %ld\n", renamed, error);
    if (renamed)
    {
        printf("existing target was replaced\n");
        return 1;
    }

    reopened = Open(targetPath, MODE_OLDFILE);
    if (reopened == 0 || Read(reopened, readback, 3) != 3 ||
        memcmp(readback, content, 3) != 0)
    {
        printf("existing target changed\n");
        return 1;
    }
    Close(reopened);
    DeleteFile(temporaryPath);
    DeleteFile(targetPath);
    printf("rename protects existing target passed\n");
    printf("CM3 DOS rename control v1 passed\n");
    return 0;
}
