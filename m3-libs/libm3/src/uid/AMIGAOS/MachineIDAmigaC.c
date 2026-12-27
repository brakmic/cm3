int MachineIDC__CanGet(unsigned char* id)
{
    for (int index = 0; index < 6; ++index)
    {
        id[index] = 0;
    }

    return 0;
}
