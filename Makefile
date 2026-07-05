#!/usr/bin/make -f

###
# 1. Project-specific settings
# Chip-specific configuration should be here:
CPU_TYPE=STM32F103xC
CPU_FAMILY=STM32F10x
CPU_TARGET=STM32F10X_HD
RELEASE_DIR=release

BIN=output
STM32_LIBSRC_MODULES=gpio rcc usart adc dac tim spi crc
SRCS=main.c
SRCS+=newlib_stubs.c

###
# 2. Toolchain-specific settings. Shouldn't be edited in most cases.
TOOLS_PREFIX=arm-none-eabi-
CC=$(TOOLS_PREFIX)gcc
AS=$(TOOLS_PREFIX)as
LD=$(TOOLS_PREFIX)gcc
SIZE=$(TOOLS_PREFIX)size
OBJCOPY=$(TOOLS_PREFIX)objcopy

###
# 3. Calculated flags. Shoudn't be edited.
CPU_TARGET_LC=$(shell echo $(CPU_TARGET) | tr '[:upper:]' '[:lower:]')
CPU_FAMILY_LC=$(shell echo $(CPU_FAMILY) | tr '[:upper:]' '[:lower:]')
GIT_REVISION=$(shell git describe --long --tags --dirty --always)

CPU_STARTUP=libstm32/CMSIS/Device/$(CPU_FAMILY)/Source/startup_$(CPU_TARGET_LC).s
CPU_SYSTEM=system_$(CPU_FAMILY_LC).c
CPU_DEFINES=-D$(CPU_TARGET)=1 -DUSE_STDPERIPH_DRIVER=1
STM_SRC=libstm32/$(CPU_FAMILY)_StdPeriph_Driver/src

STM_LIB_DIR = libstm32
STM_PERIPH_DRIVER = STM32F10x_StdPeriph_Driver

INCLUDE_FLAGS= \
    -I$(STM_LIB_DIR)/CMSIS/Include/ \
    -I$(STM_LIB_DIR)/CMSIS/Device/$(CPU_FAMILY)/Include \
    -I$(STM_LIB_DIR)/$(STM_PERIPH_DRIVER)/inc \
    -I$(STM_LIB_DIR)/libc \
    -I.

# C compiler
CFLAGS=-mcpu=cortex-m3 -mthumb -D__thumb2__=1 $(CPU_DEFINES)
CFLAGS+=-msoft-float -mno-sched-prolog -mtune=cortex-m3
CFLAGS+=-march=armv7-m -mfix-cortex-m3-ldrd -ffunction-sections -fdata-sections
CFLAGS+=-nostdlib -ffreestanding $(INCLUDE_FLAGS) $(OPTIM_FLAGS) -gdwarf-2
CFLAGS+=-fno-unwind-tables -fno-exceptions
CFLAGS+=-Wall -Wextra -Wnarrowing -Wwrite-strings -Wcast-qual -Wundef -Wstrict-prototypes -Wbad-function-cast -Werror
CFLAGS+=-DFIRMWARE_VERSION=\"$(GIT_REVISION)\" -pipe
CFLAGS+=-DDEBUG_LOG=$(DEBUG_LOG)
# FIXME: fix handling of volatile variables
CFLAGS+=-Wno-discarded-qualifiers

# Assemler
ASFLAGS=-mcpu=cortex-m3 -gdwarf-2 $(INCLUDE_FLAGS)

# Linker
LDFLAGS=-Wl,--gc-sections,--sort-section=alignment,--entry=Reset_Handler,--orphan-handling=place,--print-memory-usage,-Map=$(BIN).map
LDFLAGS+=-L libstm32/LDS -T libstm32/LDS/$(CPU_TYPE).ld

###
# 4. Build rules. Shouldn't be edited either.
STM32_LIBSRC=libstm32/CMSIS/Device/$(CPU_FAMILY)/Source/$(CPU_SYSTEM)
STM32_LIBSRC+=$(foreach module,$(STM32_LIBSRC_MODULES),$(STM_SRC)/$(CPU_FAMILY_LC)_$(module).c)
#STM32_LIBSRC+=$(STM_SRC)/misc.c libstm32/libc/stm32time.c
OBJS=startup.o $(patsubst %.c,%.o,$(STM32_LIBSRC) $(SRCS))

.PHONY: clean debug release

# Release build options:
release: OPTIM_FLAGS=-Os -fomit-frame-pointer -flto -fno-fat-lto-objects -g
release: DEBUG_LOG=0
release: $(BIN).hex
	cp -a $(BIN).hex "$(RELEASE_DIR)/home-control-$(GIT_REVISION).hex"

# Debug build options:
debug: OPTIM_FLAGS=-O0 -mapcs-frame -g3 -ggdb3
debug: DEBUG_LOG=1
debug: $(BIN).elf

$(BIN).hex: $(BIN).elf
	$(OBJCOPY) -Oihex $(BIN).elf $(BIN).hex

$(BIN).bin: $(BIN).elf
	$(OBJCOPY) -Obinary $(BIN).elf $(BIN).bin

startup.o: $(CPU_STARTUP)
	$(AS) $(ASFLAGS) $(CPU_STARTUP) -o startup.o

$(BIN).elf: $(OBJS)
	$(LD) $(CFLAGS) $(LDFLAGS) $(OBJS) -lgcc -o $(BIN).elf
	@echo '   ***' $(GIT_REVISION)
	$(SIZE) -B $(BIN).elf

clean:
	rm -f $(OBJS) *.map *.elf *.bin *.hex *.srec $(RELEASE_DIR)/*

