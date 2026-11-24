#include <stdint.h>

#define ARRAY_LEN 12

static const int32_t INPUT_ARRAY[ARRAY_LEN] = {
    42, -17, 0, 1024, -1024, 7, 7, -3, 99, -1, 256, -88};

static int32_t work_array[ARRAY_LEN];
volatile uint32_t final_checksum = 0;

static void swap_i32(int32_t *a, int32_t *b)
{
    int32_t tmp = *a;
    *a = *b;
    *b = tmp;
}

/*
 * Lomuto-style partition around middle pivot: mid = lo + ((hi - lo) / 2).
 * Branching depends directly on runtime element comparisons (arr[j] < pivot).
 */
static int32_t partition(int32_t *arr, int32_t lo, int32_t hi)
{
    int32_t mid = lo + ((hi - lo) / 2);
    int32_t pivot = arr[mid];

    /* Park pivot at arr[hi] while scanning [lo .. hi - 1] */
    swap_i32(&arr[mid], &arr[hi]);

    int32_t i = lo;
    for (int32_t j = lo; j < hi; j++)
    {
        if (arr[j] < pivot)
        {
            swap_i32(&arr[i], &arr[j]);
            i++;
        }
    }

    /* Restore pivot to its final sorted position */
    swap_i32(&arr[i], &arr[hi]);
    return i;
}

static void quicksort(int32_t *arr, int32_t lo, int32_t hi)
{
    if (lo >= hi)
    {
        return;
    }

    int32_t p = partition(arr, lo, hi);

    if (p > lo)
    {
        quicksort(arr, lo, p - 1);
    }
    if (p < hi)
    {
        quicksort(arr, p + 1, hi);
    }
}

/*
 * Deterministic 32-bit FNV-1a folding over the sorted array.
 * Exercises integer multiplication and bitwise/arithmetic operations.
 */
static uint32_t compute_checksum(const int32_t *arr, int32_t len)
{
    uint32_t hash = 0x811C9DC5u;
    const uint32_t prime = 0x01000193u;

    for (int32_t i = 0; i < len; i++)
    {
        hash ^= (uint32_t)arr[i];
        hash *= prime;
    }
    return hash;
}

int main(void)
{
    for (int32_t i = 0; i < ARRAY_LEN; i++)
    {
        work_array[i] = INPUT_ARRAY[i];
    }

    /* Spin at exit for bare-metal trace harnesses */
    for (;;)
    {
        quicksort(work_array, 0, ARRAY_LEN - 1);
        final_checksum = compute_checksum(work_array, ARRAY_LEN);

        for (int i = 0; i < 100; i++)
            ;
    }
}
