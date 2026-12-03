#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <platform.h>

void perf_report(void);

int main(void)
{
  HAL_uart_init(UART0_BASEADDR, 6000000);
  printf("[INIT]\n");

  // mark lower 128MB (includes 0-8MB sdram) I$ cacheable
  HAL_cache_set_mask(ICACHE_BASEADDR, 0x00000001);
  HAL_cache_clear_counters(ICACHE_BASEADDR);

  // mark lower 128MB (includes 0-8MB sdram) D$ cacheable
  HAL_cache_set_mask(DCACHE_BASEADDR, 0x00000001);
  HAL_cache_clear_counters(DCACHE_BASEADDR);

  perf_report();
#pragma GCC unroll 100
  for (int i = 0; i < 10000000; i++)
  {
    __asm__ __volatile__("addi x0, x0, 0" : :);
  }
  perf_report();

  while (1)
    ;
}

void perf_report()
{
  static uint64_t last_cyc = 0;
  static uint64_t last_ins = 0;

  uint64_t cycles = csr_read_mcycle();
  uint64_t instret = csr_read_minstret();
  uint64_t c_diff = cycles - last_cyc;
  uint64_t i_diff = instret - last_ins;
  last_cyc = csr_read_mcycle();
  last_ins = csr_read_minstret();

  uint32_t stall_ctr_i = HAL_cache_get_stall_ctr(ICACHE_BASEADDR);
  uint32_t hit_ctr_i = HAL_cache_get_hit_ctr(ICACHE_BASEADDR);
  uint32_t miss_ctr_i = HAL_cache_get_miss_ctr(ICACHE_BASEADDR);
  uint32_t stall_ctr_d = HAL_cache_get_stall_ctr(DCACHE_BASEADDR);
  uint32_t hit_ctr_d = HAL_cache_get_hit_ctr(DCACHE_BASEADDR);
  uint32_t miss_ctr_d = HAL_cache_get_miss_ctr(DCACHE_BASEADDR);

  float cpi_int = (float)c_diff / (float)i_diff;
  printf("[PLT] C: %llu I: %llu CPI: %.3f\n", c_diff, i_diff, cpi_int);
  float hit_rate_i = (float)hit_ctr_i / ((float)hit_ctr_i + (float)miss_ctr_i);
  float stall_per_i = (float)stall_ctr_i / ((float)hit_ctr_i + (float)miss_ctr_i);
  printf("[PLT] I$ H: %lu M: %lu (%.3f) S: %lu (%.3f)\n", hit_ctr_i, miss_ctr_i, hit_rate_i, stall_ctr_i, stall_per_i);
  float hit_rate_d = (float)hit_ctr_d / ((float)hit_ctr_d + (float)miss_ctr_d);
  float stall_per_d = (float)stall_ctr_d / ((float)hit_ctr_d + (float)miss_ctr_d);
  printf("[PLT] D$ H: %lu M: %lu (%.3f) S: %lu (%.3f)\n", hit_ctr_d, miss_ctr_d, hit_rate_d, stall_ctr_d, stall_per_d);
}
