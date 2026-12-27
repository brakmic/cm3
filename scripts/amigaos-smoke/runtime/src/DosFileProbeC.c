// The Amiga NDK and m3core.h give TEXT and BOOL different meanings.
#define TEXT M3_AMIGA_NDK_TEXT
#define BOOL M3_AMIGA_NDK_BOOL
#include <dos/dos.h>
#include <proto/dos.h>
#undef BOOL
#undef TEXT

#ifndef INCLUDED_M3CORE_H
#include "m3core.h"
#endif

#include <stdio.h>
#include <string.h>

INTEGER DosFileProbeC__Check(char* path, char* contents, INTEGER length)
{
    char readback[64];
    BPTR file = 0;
    LONG transferred = 0;
    LONG ioError = 0;
    INTEGER stage = 0;

    if (length <= 0 || length > (INTEGER)sizeof(readback)) {
        return 1;
    }

    file = Open(path, MODE_NEWFILE);
    if (file == 0) {
        ioError = IoErr();
        stage = 2;
        goto failed;
    }

    while (transferred < length) {
        LONG count = Write(file, contents + transferred, length - transferred);
        if (count <= 0) {
            ioError = IoErr();
            stage = 3;
            goto failed;
        }
        transferred += count;
    }

    // Close had no return value on Kickstart 1.3. Reopen to check the write.
    Close(file);
    file = 0;

    file = Open(path, MODE_OLDFILE);
    if (file == 0) {
        ioError = IoErr();
        stage = 4;
        goto failed;
    }

    transferred = 0;
    while (transferred < length) {
        LONG count = Read(file, readback + transferred, length - transferred);
        if (count < 0) {
            ioError = IoErr();
            stage = 5;
            goto failed;
        }
        if (count == 0) {
            stage = 6;
            goto failed;
        }
        transferred += count;
    }

    if (memcmp(readback, contents, length) != 0 || Read(file, readback, 1) != 0) {
        stage = 7;
        goto failed;
    }

    Close(file);
    if (!DeleteFile(path)) {
        ioError = IoErr();
        stage = 8;
        goto failed;
    }
    return 0;

failed:
    if (file != 0) {
        Close(file);
    }
    printf("CM3 Amiga DOS probe failed stage=%ld ioerr=%ld\n",
           (long)stage, (long)ioError);
    fflush(stdout);
    return stage;
}
