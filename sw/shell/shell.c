#include <stdio.h>
#include <string.h>
#include <platform.h>
#include <shell.h>

#include "m_argv.h"
#include "d_main.h"

typedef void (*shell_fp_t)(int, const char **);

struct SHELL_CMD
{
  char *name;
  shell_fp_t cmd;
  char *help;
};

void cmd_help(int, const char **);
void cmd_sdl(int, const char **);
void cmd_mw(int, const char **);
void cmd_md(int, const char **);
void cmd_set_plt(int, const char **);
void cmd_vga_init(int, const char **);
void cmd_set_px(int, const char **);
void cmd_doom(int, const char **);

struct SHELL_CMD gaShellCmds[] =
    {
        {"help", cmd_help, "print this help"},
        {"sdl", cmd_sdl, "set debug level. sdl <Level>"},
        {"mw", cmd_mw, "memory write. mw <Address> <Data> <?Count>"},
        {"md", cmd_md, "memory display. mw <Address> <?Count>"},
        {"set_plt", cmd_set_plt, "set vga palette. set_pal <R> <G> <B>"},
        {"vga_init", cmd_vga_init, "vga init"},
        {"set_px", cmd_set_px, "set pixel. set_px <X> <Y> <C>"},
        {"doom", cmd_doom, "DOOM! fck yeah!"}};

#define SHELL_NUM_CMDS (sizeof(gaShellCmds) / sizeof(gaShellCmds[0]))

void SHELL_init()
{
  printf(SHELL_STR);
  fflush(stdout);
}

void SHELL_check()
{
  static char buf[256] = {0};
  static int idx = 0;

  if (HAL_uart_available(SHELL_UART_BASEADDR))
  {
    char c = HAL_uart_getc(SHELL_UART_BASEADDR);
    if (c == '\r')
    {
      putchar(c);
      buf[idx] = 0;
      idx = 0;
      SHELL_parse(buf);
      printf(SHELL_STR);
    }
    else if (c == '\b')
    {
      if (idx > 0)
      {
        idx--;
        printf("\b \b");
      }
    }
    else
    {
      buf[idx++] = c;
      putchar(c);
    }
    fflush(stdout);
  }
}

void SHELL_parse(char *s)
{
  int argc = 0;
  const char *argv[SHELL_MAX_ARGS];

  dbgPrintf(4, "[SHELL] parsing %s\n", s);

  char *token = strtok(s, " ");
  while (token)
  {
    argv[argc++] = token;
    token = strtok(NULL, " ");
  }

  for (int i = 0; i < SHELL_NUM_CMDS; i++)
  {
    int r = strcmp(argv[0], gaShellCmds[i].name);
    if (!r)
    {
      gaShellCmds[i].cmd(argc, argv);
      return;
    }
  }
  dbgPrintf(4, "[SHELL] failed to parse %d\n", argc);
}

/*****************************************************************************/

void cmd_help(int argc, const char **argv)
{
  printf("-- SHELL --\ncommand list:\n");
  for (int i = 0; i < SHELL_NUM_CMDS; i++)
  {
    printf("\t%s -> %s\n", gaShellCmds[i].name, gaShellCmds[i].help);
  }
  printf("-- END --\n");
}

void cmd_sdl(int argc, const char **argv)
{
  if (argc != 2)
  {
    printf("error: usage: sdl <LEVEL>\n");
    return;
  }

  int lvl = atoi(argv[1]);
  setDebugLevel(lvl);
  printf("new debug level: %d\n", lvl);
}

void cmd_mw(int argc, const char **argv)
{
  if (argc < 3)
  {
    printf("error: usage: mw <A> <D> <?C>\n");
    return;
  }

  uint32_t addr = strtoul(argv[1], NULL, 0);
  uint32_t data = strtoul(argv[2], NULL, 0);
  int count = 1;
  if (argc > 3)
    count = strtol(argv[3], NULL, 0);

  for (int i = 0; i < count; i++)
  {
    ((uint32_t *)addr)[i] = data;
  }
}

void cmd_md(int argc, const char **argv)
{
  if (argc < 2)
  {
    printf("error: usage: md <A> <?C>\n");
    return;
  }

  uint32_t addr = strtoul(argv[1], NULL, 0);
  int count = 1;
  if (argc > 2)
    count = strtoul(argv[2], NULL, 0);

  for (int i = 0; i < count; i++)
  {
    uint32_t data = ((uint32_t *)addr)[i];
    printf("0x%08X: 0x%08X\n", addr + 4 * i, data);
  }
}

void cmd_set_plt(int argc, const char **argv)
{
  if (argc != 4)
  {
    printf("error: usage: set_pal <RED> <GREEN> <BLUE>\n");
    return;
  }

  int r = atoi(argv[1]);
  int g = atoi(argv[2]);
  int b = atoi(argv[3]);

  // volatile struct HAL_VGA *spVga0 = VGA0_BASEADDR;
  // spVga0->fb_addr = (uint32_t)NULL;
  // spVga0->control.dma_mask = 1;

  volatile uint32_t *plt = VGA0_PALADDR;
  for (int i = 0; i < 256; i++)
  {
    uint32_t v = ((uint32_t)b << 16) | ((uint32_t)g << 8) | ((uint32_t)r);
    plt[i] = v;
  }
}

void cmd_vga_init(int argc, const char **argv)
{
  char *ptr = malloc(320 * 240 + 4);
  ptr = (char *)(((intptr_t)ptr + 3) & ~3);

  volatile uint32_t *plt = VGA0_PALADDR;
  for (int i = 0; i < 256; i++)
  {
    uint32_t v = i << 8;
    plt[i] = v;
  }

  memset(ptr, 0, 320 * 240);

  volatile struct HAL_VGA *spVga0 = VGA0_BASEADDR;
  spVga0->fb_addr = (uint32_t)ptr;
  spVga0->control.dma_mask = 1;

  printf("vga framebuffer addr: 0x%08X\n", (intptr_t)ptr);
}

void cmd_set_px(int argc, const char **argv)
{
  if (argc != 4)
  {
    printf("error: usage: set_px <X> <Y> <C>\n");
    return;
  }

  int x = atoi(argv[1]);
  int y = atoi(argv[2]);
  int c = atoi(argv[3]);

  volatile struct HAL_VGA *spVga0 = VGA0_BASEADDR;
  char *ptr = (char *)(spVga0->fb_addr);
  ptr[320 * y + x] = c;
}

void cmd_doom(int argc, const char **argv)
{
  myargc = argc;
  myargv = (char **)argv;

  printf("Calling D_DoomMain()...");
  D_DoomMain();
}