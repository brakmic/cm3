#include <stdio.h>

extern "C" char* RTOS__GetMemory(int size);
extern "C" void RTOS__FreeMemory(char* address, int size);

int main()
{
    if (RTOS__GetMemory(0) != nullptr)
        return 1;

    // Five collector pages are the current initial heap request.
    const int size = 5 * 65536;
    char* memory = RTOS__GetMemory(size);
    if (memory == nullptr)
        return 2;

    memory[0] = 17;
    memory[size - 1] = 29;
    if (memory[0] != 17 || memory[size - 1] != 29)
        return 3;

    RTOS__FreeMemory(memory, size);
    puts("Amiga Exec memory probe passed");
    return 0;
}
