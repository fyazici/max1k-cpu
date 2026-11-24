#include <stdint.h>
#include <stdio.h>

#define MT_N 624
#define MT_M 397
#define MT_MATRIX_A 0x9908b0dfU
#define MT_UPPER_MASK 0x80000000U
#define MT_LOWER_MASK 0x7fffffffU

typedef struct
{
    uint32_t state[MT_N];
    uint32_t index;
} mt19937_t;

/* Initialize the generator with a 32-bit seed */
void mt_seed(mt19937_t *mt, uint32_t seed)
{
    mt->state[0] = seed;
    for (uint32_t i = 1; i < MT_N; i++)
    {
        mt->state[i] = 1812433253U * (mt->state[i - 1] ^ (mt->state[i - 1] >> 30)) + i;
    }
    mt->index = MT_N;
}

/* Twist: generate the next 624 values in the state array */
static void mt_twist(mt19937_t *mt)
{
    static const uint32_t mag01[2] = {0x0U, MT_MATRIX_A};
    uint32_t y;
    int i;

    for (i = 0; i < MT_N - MT_M; i++)
    {
        y = (mt->state[i] & MT_UPPER_MASK) | (mt->state[i + 1] & MT_LOWER_MASK);
        mt->state[i] = mt->state[i + MT_M] ^ (y >> 1) ^ mag01[y & 0x1U];
    }
    for (; i < MT_N - 1; i++)
    {
        y = (mt->state[i] & MT_UPPER_MASK) | (mt->state[i + 1] & MT_LOWER_MASK);
        mt->state[i] = mt->state[i + (MT_M - MT_N)] ^ (y >> 1) ^ mag01[y & 0x1U];
    }
    y = (mt->state[MT_N - 1] & MT_UPPER_MASK) | (mt->state[0] & MT_LOWER_MASK);
    mt->state[MT_N - 1] = mt->state[MT_M - 1] ^ (y >> 1) ^ mag01[y & 0x1U];

    mt->index = 0;
}

/* Return a uniformly distributed 32-bit unsigned integer */
uint32_t mt_rand_u32(mt19937_t *mt)
{
    if (mt->index >= MT_N)
    {
        mt_twist(mt);
    }

    uint32_t y = mt->state[mt->index++];

    /* Tempering */
    y ^= (y >> 11);
    y ^= (y << 7) & 0x9d2c5680U;
    y ^= (y << 15) & 0xefc60000U;
    y ^= (y >> 18);

    return y;
}

volatile uint32_t final_checksum = 0;

/* Example usage */
int main(void)
{
    mt19937_t rng;
    mt_seed(&rng, 5489U); // Standard default seed

    for (int i = 0; i < 100; i++)
    {
        mt_rand_u32(&rng);
    }
    final_checksum = mt_rand_u32(&rng);

#ifdef __RISCV__
    __asm__ __volatile__("ebreak");
    for (;;)
    {
    }
#else
    printf("%08X\n", final_checksum);
#endif
}
