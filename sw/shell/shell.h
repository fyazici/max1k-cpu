#ifndef _SHELL_H_
#define _SHELL_H_

#include <platform.h>

#ifndef SHELL_UART_BASEADDR
#define SHELL_UART_BASEADDR UART0_BASEADDR
#endif

#ifndef SHELL_STR
#define SHELL_STR "\n[max10k-cpu] $ "
#endif

#ifndef SHELL_MAX_ARGS
#define SHELL_MAX_ARGS 16
#endif

void SHELL_init();
void SHELL_check();
void SHELL_parse();

#endif _SHELL_H_
