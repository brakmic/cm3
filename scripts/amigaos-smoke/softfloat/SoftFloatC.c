#include <stdio.h>

typedef union FloatBits
{
    float value;
    unsigned long bits;
} FloatBits;

static float FromBits(unsigned long bits)
{
    FloatBits number;
    number.bits = bits;
    return number.value;
}

static unsigned long ToBits(float value)
{
    FloatBits number;
    number.value = value;
    return number.bits;
}

static int CheckExact(const char *name, float value, unsigned long expected)
{
    unsigned long actual = ToBits(value);

    if (actual == expected)
        return 0;

    printf("%s: expected %08lx, got %08lx\n", name, expected, actual);
    return 1;
}

int main(void)
{
    volatile float one = 1.0f;
    volatile float oneAndHalf = 1.5f;
    volatile float twoAndQuarter = 2.25f;
    volatile float twoAndHalf = 2.5f;
    volatile float sevenAndHalf = 7.5f;
    volatile float three = 3.0f;
    volatile float zero = 0.0f;
    volatile float negativeZero = FromBits(0x80000000UL);
    volatile float smallestNormal = FromBits(0x00800000UL);
    volatile float smallestSubnormal = FromBits(0x00000001UL);
    int failures = 0;
    unsigned long nanBits;

    failures += CheckExact("addition", oneAndHalf + twoAndQuarter,
                           0x40700000UL);
    failures += CheckExact("subtraction", sevenAndHalf - twoAndQuarter,
                           0x40a80000UL);
    failures += CheckExact("multiplication", oneAndHalf * twoAndQuarter,
                           0x40580000UL);
    failures += CheckExact("division", sevenAndHalf / twoAndHalf,
                           0x40400000UL);
    failures += CheckExact("rounding", one / three, 0x3eaaaaabUL);
    failures += CheckExact("subnormal", smallestNormal / 2.0f,
                           0x00400000UL);
    failures += CheckExact("underflow", smallestSubnormal / 2.0f,
                           0x00000000UL);
    failures += CheckExact("negative zero", negativeZero + negativeZero,
                           0x80000000UL);
    failures += CheckExact("infinity", one / zero, 0x7f800000UL);

    nanBits = ToBits(zero / zero);
    if ((nanBits & 0x7f800000UL) != 0x7f800000UL ||
        (nanBits & 0x007fffffUL) == 0)
    {
        printf("NaN: got %08lx\n", nanBits);
        failures++;
    }

    if (failures != 0)
        return 1;

    puts("CM3 Amiga software float passed");
    return 0;
}
