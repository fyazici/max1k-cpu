# --- Compiler and Flags ---
PREFIX  ?= riscv32-unknown-elf
CC      := $(PREFIX)-gcc
LD      := $(PREFIX)-gcc
AR      := $(PREFIX)-ar
AS      := $(PREFIX)-as
SIZE    := $(PREFIX)-size
OBJCOPY := $(PREFIX)-objcopy
OBJDUMP := $(PREFIX)-objdump

CFLAGS  += -std=c99
CFLAGS  += -march=rv32im_zicsr_zba -mabi=ilp32
CFLAGS  += -fno-common -ffunction-sections -fdata-sections 

LDFLAGS += --static -nostartfiles -flto=auto
LDFLAGS += -Tlscript.ld
LDFLAGS += -march=rv32im_zicsr -mabi=ilp32
LDFLAGS += -Wl,--gc-sections
LDFLAGS += -Wl,--start-group -lc -lgcc -lnosys -Wl,--end-group

all:
	$(CC) $(CFLAGS) -c testsuite.S -o testsuite.o
	$(LD) $(LDFLAGS) testsuite.o -o testsuite.elf
	$(OBJCOPY) -Obinary testsuite.elf testsuite.bin
	$(OBJDUMP) -ds testsuite.elf >testsuite_dump.S
	./bin2mif testsuite.bin testsuite.mif

clean:
	rm *.o *.elf *.bin *.mif
	rm testsuite_dump.S
