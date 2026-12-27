#include <stdio.h>
#include <unistd.h>

extern "C" void* RTLinker__GetEnvironmentStrings(void* fromMain);

int main(int argc, char** argv, char** fromMain)
{
    (void)argc;
    (void)argv;

    char** values = (char**)RTLinker__GetEnvironmentStrings(fromMain);
    if (values == nullptr || values != environ)
        return 1;

    puts("Amiga environment probe passed");
    return 0;
}
