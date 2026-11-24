// Emacs style mode select   -*- C++ -*-
//-----------------------------------------------------------------------------
//
// $Id:$
//
// Copyright (C) 1993-1996 by id Software, Inc.
//
// This source is available for distribution and/or modification
// only under the terms of the DOOM Source Code License as
// published by id Software. All rights reserved.
//
// The source is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// FITNESS FOR A PARTICULAR PURPOSE. See the DOOM Source Code License
// for more details.
//
// $Log:$
//
// DESCRIPTION:
//	DOOM graphics stuff for X11, UNIX.
//
//-----------------------------------------------------------------------------

static const char
		rcsid[] = "$Id: i_x.c,v 1.6 1997/02/03 22:45:10 b1 Exp $";

#include <stdlib.h>
#include <unistd.h>

#include <stdarg.h>
#include <sys/time.h>
#include <sys/types.h>
#include <errno.h>
#include <signal.h>

#include "doomstat.h"
#include "i_system.h"
#include "v_video.h"
#include "m_argv.h"
#include "d_main.h"

#include "doomdef.h"

#include <platform.h>

volatile struct HAL_VGA *spVga0 = VGA0_BASEADDR;

void I_ShutdownGraphics(void)
{
}

//
// I_StartFrame
//
void I_StartFrame(void)
{
}

void I_GetEvent(void)
{
	volatile struct HAL_Uart *spUart0 = UART0_BASEADDR;
	if (spUart0->status.rx_valid)
	{
		char c = spUart0->rxr;
		int d = 0;
		event_t ev;

		printf("key: %d\n", (int)c);

		switch (c)
		{
		case 'a':
			ev.type = ev_keydown;
			ev.data1 = KEY_LEFTARROW;
			D_PostEvent(&ev);
			break;
		case 'A':
			ev.type = ev_keyup;
			ev.data1 = KEY_LEFTARROW;
			D_PostEvent(&ev);
			break;

		case 'd':
			ev.type = ev_keydown;
			ev.data1 = KEY_RIGHTARROW;
			D_PostEvent(&ev);
			break;
		case 'D':
			ev.type = ev_keyup;
			ev.data1 = KEY_RIGHTARROW;
			D_PostEvent(&ev);
			break;

		case 's':
			ev.type = ev_keydown;
			ev.data1 = KEY_DOWNARROW;
			D_PostEvent(&ev);
			break;
		case 'S':
			ev.type = ev_keyup;
			ev.data1 = KEY_DOWNARROW;
			D_PostEvent(&ev);
			break;

		case 'w':
			ev.type = ev_keydown;
			ev.data1 = KEY_UPARROW;
			D_PostEvent(&ev);
			break;
		case 'W':
			ev.type = ev_keyup;
			ev.data1 = KEY_UPARROW;
			D_PostEvent(&ev);
			break;

		case 'e':
			ev.type = ev_keydown;
			ev.data1 = ' ';
			D_PostEvent(&ev);
			break;
		case 'E':
			ev.type = ev_keyup;
			ev.data1 = ' ';
			D_PostEvent(&ev);
			break;

		case 'f':
			ev.type = ev_keydown;
			ev.data1 = KEY_ENTER;
			D_PostEvent(&ev);
			break;
		case 'F':
			ev.type = ev_keyup;
			ev.data1 = KEY_ENTER;
			D_PostEvent(&ev);
			break;

		case 'q':
			ev.type = ev_keydown;
			ev.data1 = KEY_ESCAPE;
			D_PostEvent(&ev);
			break;
		case 'Q':
			ev.type = ev_keyup;
			ev.data1 = KEY_ESCAPE;
			D_PostEvent(&ev);
			break;

		case 'p':
			ev.type = ev_keydown;
			ev.data1 = KEY_RCTRL;
			D_PostEvent(&ev);
			break;
		case 'P':
			ev.type = ev_keyup;
			ev.data1 = KEY_RCTRL;
			D_PostEvent(&ev);
			break;

		default:
			ev.type = ev_keydown;
			ev.data1 = c;
			D_PostEvent(&ev);
			break;
		}
	}
}

//
// I_StartTic
//
void I_StartTic(void)
{
	I_GetEvent();
}

//
// I_UpdateNoBlit
//
void I_UpdateNoBlit(void)
{
}

char myPalette[256 * 3];

//
// I_FinishUpdate
//
void I_FinishUpdate(void)
{
	static int frame_ctr = 0;
	frame_ctr++;

	((volatile struct HAL_Gpio *)GPIO0_BASEADDR)->odr = frame_ctr;

#ifdef XTERM_VIDEO
	char buf[4096];
	const char *scr = screens[0];

	printf("\033[H");
	for (int y = 0; y < 200; y += 4)
	{
		memset(buf, 0, sizeof(buf));
		char *ptr = buf;

		for (int x = 0; x < 320; x += 4)
		{
			char c = scr[y * 320 + x];
			int r = myPalette[3 * c + 0];
			int g = myPalette[3 * c + 1];
			int b = myPalette[3 * c + 2];
			ptr += sprintf(ptr, "\033[48;2;%d;%d;%dm ", r, g, b);
		}

		puts(buf);
	}
#else

#ifdef VGA_VIDEO
	// fast blit? double buffering for flicker?
	// 320*20 => vertical centering
	memcpy((void *)spVga0->fb_addr + 320 * 20, screens[0], 320 * 200);
#endif

	static uint64_t last_cyc = 0;
	static uint64_t last_ins = 0;

	uint64_t cycles = csr_read_mcycle();
	if ((cycles - last_cyc) > PERIPH_CLK_HZ) // every 1 sec
	{
		uint64_t instret = csr_read_minstret();
		uint64_t c_diff = cycles - last_cyc;
		uint64_t i_diff = instret - last_ins;
		last_cyc = cycles;
		last_ins = instret;

		uint32_t stall_ctr_i = HAL_cache_get_stall_ctr(ICACHE_BASEADDR);
		uint32_t hit_ctr_i = HAL_cache_get_hit_ctr(ICACHE_BASEADDR);
		uint32_t miss_ctr_i = HAL_cache_get_miss_ctr(ICACHE_BASEADDR);
		uint32_t stall_ctr_d = HAL_cache_get_stall_ctr(DCACHE_BASEADDR);
		uint32_t hit_ctr_d = HAL_cache_get_hit_ctr(DCACHE_BASEADDR);
		uint32_t miss_ctr_d = HAL_cache_get_miss_ctr(DCACHE_BASEADDR);
		HAL_cache_clear_counters(ICACHE_BASEADDR);
		HAL_cache_clear_counters(DCACHE_BASEADDR);

		printf("[PLT] FPS=%.3f\n", (float)frame_ctr / ((float)c_diff / PERIPH_CLK_HZ));

		float cpi_int = (float)c_diff / (float)i_diff;
		printf("[PLT] C: %llu I: %llu CPI: %.3f\n", c_diff, i_diff, cpi_int);
		float hit_rate_i = (float)hit_ctr_i / ((float)hit_ctr_i + (float)miss_ctr_i);
		float stall_per_i = (float)stall_ctr_i / ((float)hit_ctr_i + (float)miss_ctr_i);
		printf("[PLT] I$ H: %u M: %u (%.3f) S: %u (%.3f)\n", hit_ctr_i, miss_ctr_i, hit_rate_i, stall_ctr_i, stall_per_i);
		float hit_rate_d = (float)hit_ctr_d / ((float)hit_ctr_d + (float)miss_ctr_d);
		float stall_per_d = (float)stall_ctr_d / ((float)hit_ctr_d + (float)miss_ctr_d);
		printf("[PLT] D$ H: %u M: %u (%.3f) S: %u (%.3f)\n", hit_ctr_d, miss_ctr_d, hit_rate_d, stall_ctr_d, stall_per_d);

		frame_ctr = 0;
	}
#endif
}

//
// I_ReadScreen
//
void I_ReadScreen(byte *scr)
{
	memcpy(scr, screens[0], SCREENWIDTH * SCREENHEIGHT);
}

//
// I_SetPalette
//
void I_SetPalette(byte *palette)
{
#ifdef XTERM_VIDEO
	memcpy(myPalette, palette, sizeof(myPalette));
#endif

#ifdef VGA_VIDEO
	volatile uint32_t *plt = VGA0_PALADDR;
	for (int i = 0; i < 256; i++)
	{
		uint32_t v = ((uint32_t)palette[3 * i + 2] << 16) | ((uint32_t)palette[3 * i + 1] << 8) | ((uint32_t)palette[3 * i]);
		plt[i] = v;
	}
#endif
}

void I_InitGraphics(void)
{
	byte *ptr = malloc(SCREENWIDTH * SCREENHEIGHT + 4);
	ptr = (byte *)(((intptr_t)ptr + 3) & ~3);
	screens[0] = ptr;
	memset(ptr, 0, SCREENWIDTH * SCREENHEIGHT);

#ifdef XTERM_VIDEO
	// set up terminal
	printf("\033[8;101;160t");
#endif

#ifdef VGA_VIDEO
	ptr = malloc(320 * 240 + 4);
	ptr = (byte *)(((intptr_t)ptr + 3) & ~3);
	memset(ptr, 0, 320 * 240);

	spVga0->fb_addr = (uint32_t)ptr;
	spVga0->control.dma_mask = 1;
#endif
}
