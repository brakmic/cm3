#include <stdio.h>

extern "C" char* RTThreadAmigaC__StackUpper(void);
extern "C" void RTThreadAmigaC__SaveRegisters(char* storage);

int main()
{
    char marker = 0;
    char registers[64 * sizeof(void*)];
    char* upper = RTThreadAmigaC__StackUpper();
    if (upper == nullptr || upper <= &marker)
        return 1;

    RTThreadAmigaC__SaveRegisters(registers);
    bool hasRegisterValue = false;
    for (unsigned int index = 0; index < sizeof(registers); ++index)
        hasRegisterValue |= registers[index] != 0;

    if (!hasRegisterValue)
        return 2;

    puts("Amiga task stack probe passed");
    return 0;
}
