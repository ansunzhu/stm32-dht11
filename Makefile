CC      = arm-none-eabi-gcc
AS      = arm-none-eabi-as
LD      = arm-none-eabi-ld
OBJCOPY = arm-none-eabi-objcopy
SIZE    = arm-none-eabi-size

TARGET  = stm32-dht11

CFLAGS  = -mcpu=cortex-m3 -mthumb -Wall -Wextra -O2 \
          -ffunction-sections -fdata-sections \
          -I Core/Inc -I CMSIS

LDFLAGS = -mcpu=cortex-m3 -mthumb \
          -T Linker/STM32F103C8Tx_FLASH.ld \
          --specs=nano.specs --specs=nosys.specs \
          -Wl,--gc-sections \
          -Wl,-Map=$(TARGET).map

SRC_C   = Core/Src/main.c \
          Core/Src/dht11.c \
          Core/Src/usart.c

SRC_S   = Startup/startup_stm32f103xb.s

OBJ_C   = $(SRC_C:.c=.o)
OBJ_S   = $(SRC_S:.s=.o)
OBJS    = $(OBJ_S) $(OBJ_C)

all: $(TARGET).elf $(TARGET).hex $(TARGET).bin
	$(SIZE) $(TARGET).elf

$(TARGET).elf: $(OBJS)
	$(CC) $(LDFLAGS) -o $@ $^

$(TARGET).hex: $(TARGET).elf
	$(OBJCOPY) -O ihex $< $@

$(TARGET).bin: $(TARGET).elf
	$(OBJCOPY) -O binary $< $@

%.o: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

%.o: %.s
	$(AS) -mcpu=cortex-m3 -mthumb -o $@ $<

clean:
	rm -f $(OBJS) $(TARGET).elf $(TARGET).hex $(TARGET).bin $(TARGET).map

flash: $(TARGET).hex
	st-flash write $(TARGET).hex 0x08000000

.PHONY: all clean flash
