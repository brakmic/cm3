#ifdef __cplusplus
extern "C" {
#endif

int amiga_abi_echo(int number, long long wide, void *address)
{
    return number + (int)wide + (address != 0);
}

#ifdef __cplusplus
}
#endif
