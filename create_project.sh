#!/bin/bash
mkdir -p stm32-dht11/{Core/Inc,Core/Src,Startup,Linker,CMSIS}

cat > stm32-dht11/Core/Inc/main.h << 'EOF'
#ifndef MAIN_H
#define MAIN_H

#include "stm32f103xb.h"

#define HSE_VALUE    8000000U
#define HSI_VALUE    8000000U

void SystemInit(void);

#endif
EOF

cat > stm32-dht11/Core/Inc/dht11.h << 'EOF'
#ifndef DHT11_H
#define DHT11_H

#include "stm32f103xb.h"

#define DHT11_PORT  GPIOA
#define DHT11_PIN   5

#define DHT11_OK       0
#define DHT11_ERROR    1

typedef struct {
    uint8_t humidity_int;
    uint8_t humidity_dec;
    uint8_t temp_int;
    uint8_t temp_dec;
    uint8_t checksum;
} DHT11_Data_t;

void DHT11_Init(void);
uint8_t DHT11_Read(DHT11_Data_t *data);

#endif
EOF

cat > stm32-dht11/Core/Inc/usart.h << 'EOF'
#ifndef USART_H
#define USART_H

#include "stm32f103xb.h"

void USART1_Init(void);
void USART1_SendChar(char ch);
void USART1_SendString(const char *str);
void USART1_Printf(const char *fmt, ...);

#endif
EOF

cat > stm32-dht11/Core/Src/main.c << 'EOF'
#include "main.h"
#include "dht11.h"
#include "usart.h"

uint32_t SystemCoreClock = 72000000;

void SystemInit(void)
{
    RCC->CR |= RCC_CR_HSEON;
    while (!(RCC->CR & RCC_CR_HSERDY));

    FLASH->ACR |= FLASH_ACR_PRFTBE;
    FLASH->ACR &= ~FLASH_ACR_LATENCY;
    FLASH->ACR |= FLASH_ACR_LATENCY_2;

    RCC->CFGR |= RCC_CFGR_HPRE_DIV1;
    RCC->CFGR |= RCC_CFGR_PPRE2_DIV1;
    RCC->CFGR |= RCC_CFGR_PPRE1_DIV2;

    RCC->CFGR &= ~RCC_CFGR_PLLSRC;
    RCC->CFGR |= RCC_CFGR_PLLSRC_Msk;
    RCC->CFGR &= ~RCC_CFGR_PLLMULL;
    RCC->CFGR |= RCC_CFGR_PLLMULL9;

    RCC->CR |= RCC_CR_PLLON;
    while (!(RCC->CR & RCC_CR_PLLRDY));

    RCC->CFGR &= ~RCC_CFGR_SW;
    RCC->CFGR |= RCC_CFGR_SW_PLL;
    while ((RCC->CFGR & RCC_CFGR_SWS) != RCC_CFGR_SWS_PLL);

    SystemCoreClock = 72000000;
}

static void delay_ms(uint32_t ms)
{
    for (uint32_t i = 0; i < ms; i++) {
        for (volatile uint32_t j = 0; j < 8000; j++) {
            __NOP();
        }
    }
}

int main(void)
{
    DHT11_Data_t dht11_data;

    SystemInit();

    USART1_Init();
    DHT11_Init();

    USART1_SendString("\r\n=== STM32 DHT11 Temperature & Humidity Reader ===\r\n");
    USART1_SendString("MCU: STM32F103C8T6 @ 72MHz\r\n");
    USART1_SendString("Sensor: DHT11 on PA5\r\n");
    USART1_SendString("UART: 115200 bps on PA9/PA10\r\n");
    USART1_SendString("================================================\r\n\r\n");

    while (1) {
        if (DHT11_Read(&dht11_data) == DHT11_OK) {
            USART1_Printf("Temp: %d.%d C  |  Humidity: %d.%d %%\r\n",
                          dht11_data.temp_int, dht11_data.temp_dec,
                          dht11_data.humidity_int, dht11_data.humidity_dec);
        } else {
            USART1_SendString("DHT11 read error, retrying...\r\n");
        }

        delay_ms(2000);
    }
}

void HardFault_Handler(void)   { while (1); }
void MemManage_Handler(void)   { while (1); }
void BusFault_Handler(void)    { while (1); }
void UsageFault_Handler(void)  { while (1); }
EOF

cat > stm32-dht11/Core/Src/dht11.c << 'EOF'
#include "dht11.h"

static void delay_us(uint32_t us)
{
    uint32_t ticks = us * (SystemCoreClock / 8000000);
    while (ticks--) {
        __NOP();
    }
}

static void delay_ms(uint32_t ms)
{
    while (ms--) {
        delay_us(1000);
    }
}

static void DHT11_SetPinOutput(void)
{
    GPIOA->CRL &= ~(0xF << (DHT11_PIN * 4));
    GPIOA->CRL |= (0x3 << (DHT11_PIN * 4));
}

static void DHT11_SetPinInput(void)
{
    GPIOA->CRL &= ~(0xF << (DHT11_PIN * 4));
    GPIOA->CRL |= (0x8 << (DHT11_PIN * 4));
}

static void DHT11_WritePin(uint8_t state)
{
    if (state) {
        DHT11_PORT->BSRR = (1 << DHT11_PIN);
    } else {
        DHT11_PORT->BRR = (1 << DHT11_PIN);
    }
}

static uint8_t DHT11_ReadPin(void)
{
    return (DHT11_PORT->IDR >> DHT11_PIN) & 0x01;
}

void DHT11_Init(void)
{
    RCC->APB2ENR |= RCC_APB2ENR_IOPAEN;
    DHT11_SetPinOutput();
    DHT11_WritePin(1);
}

static uint8_t DHT11_CheckResponse(void)
{
    uint8_t timeout = 0;

    DHT11_SetPinInput();
    while (DHT11_ReadPin() && timeout < 100) { timeout++; delay_us(1); }
    if (timeout >= 100) return DHT11_ERROR;

    timeout = 0;
    while (!DHT11_ReadPin() && timeout < 100) { timeout++; delay_us(1); }
    if (timeout >= 100) return DHT11_ERROR;

    timeout = 0;
    while (DHT11_ReadPin() && timeout < 100) { timeout++; delay_us(1); }
    if (timeout >= 100) return DHT11_ERROR;

    return DHT11_OK;
}

static uint8_t DHT11_ReadByte(void)
{
    uint8_t i, byte = 0;

    for (i = 0; i < 8; i++) {
        uint8_t timeout = 0;
        while (!DHT11_ReadPin() && timeout < 100) { timeout++; delay_us(1); }

        delay_us(30);

        if (DHT11_ReadPin()) {
            byte |= (1 << (7 - i));
            timeout = 0;
            while (DHT11_ReadPin() && timeout < 100) { timeout++; delay_us(1); }
        }
    }

    return byte;
}

uint8_t DHT11_Read(DHT11_Data_t *data)
{
    DHT11_SetPinOutput();
    DHT11_WritePin(0);
    delay_ms(20);
    DHT11_WritePin(1);
    delay_us(30);

    if (DHT11_CheckResponse() != DHT11_OK) {
        return DHT11_ERROR;
    }

    data->humidity_int = DHT11_ReadByte();
    data->humidity_dec = DHT11_ReadByte();
    data->temp_int     = DHT11_ReadByte();
    data->temp_dec     = DHT11_ReadByte();
    data->checksum     = DHT11_ReadByte();

    if (data->checksum !=
        (data->humidity_int + data->humidity_dec +
         data->temp_int + data->temp_dec)) {
        return DHT11_ERROR;
    }

    return DHT11_OK;
}
EOF

cat > stm32-dht11/Core/Src/usart.c << 'EOF'
#include "usart.h"
#include <stdarg.h>

void USART1_Init(void)
{
    RCC->APB2ENR |= RCC_APB2ENR_IOPAEN;
    RCC->APB2ENR |= RCC_APB2ENR_USART1EN;

    GPIOA->CRH &= ~(0xF << 4);
    GPIOA->CRH |= (0xB << 4);

    GPIOA->CRH &= ~(0xF << 8);
    GPIOA->CRH |= (0x4 << 8);

    USART1->BRR = 0x1D4C;

    USART1->CR1 |= USART_CR1_TE;
    USART1->CR1 |= USART_CR1_RE;
    USART1->CR1 |= USART_CR1_UE;
}

void USART1_SendChar(char ch)
{
    while (!(USART1->SR & USART_SR_TXE));
    USART1->DR = (uint8_t)ch;
}

void USART1_SendString(const char *str)
{
    while (*str) {
        USART1_SendChar(*str++);
    }
}

static char *itoa(int value, char *buf, int base)
{
    char *p = buf;
    char *p1, *p2;
    unsigned int ud = value;
    int divisor = 10;

    if (base == 10 && value < 0) {
        *p++ = '-';
        buf++;
        ud = -value;
    } else if (base == 16) {
        divisor = 16;
    }

    do {
        int remainder = ud % divisor;
        *p++ = (remainder < 10) ? (remainder + '0') : (remainder - 10 + 'A');
    } while (ud /= divisor);

    *p = 0;

    p1 = buf;
    p2 = p - 1;
    while (p1 < p2) {
        char tmp = *p1;
        *p1 = *p2;
        *p2 = tmp;
        p1++;
        p2--;
    }

    return buf;
}

void USART1_Printf(const char *fmt, ...)
{
    va_list args;
    char buf[16];
    int d;
    const char *s;

    va_start(args, fmt);

    while (*fmt) {
        if (*fmt == '%') {
            fmt++;
            switch (*fmt) {
            case 'd':
                d = va_arg(args, int);
                itoa(d, buf, 10);
                USART1_SendString(buf);
                break;
            case 's':
                s = va_arg(args, const char *);
                USART1_SendString(s);
                break;
            case 'x':
                d = va_arg(args, int);
                itoa(d, buf, 16);
                USART1_SendString(buf);
                break;
            case 'c':
                d = va_arg(args, int);
                USART1_SendChar((char)d);
                break;
            case '%':
                USART1_SendChar('%');
                break;
            default:
                USART1_SendChar('%');
                USART1_SendChar(*fmt);
                break;
            }
        } else {
            USART1_SendChar(*fmt);
        }
        fmt++;
    }

    va_end(args);
}
EOF

cat > stm32-dht11/Startup/startup_stm32f103xb.s << 'EOF'
.syntax unified
.cpu cortex-m3
.fpu softvfp
.thumb

.global  Reset_Handler
.section .isr_vector, "a", %progbits
.type    Reset_Handler, %function

Vector_Table:
    .word  _estack
    .word  Reset_Handler
    .word  NMI_Handler
    .word  HardFault_Handler
    .word  MemManage_Handler
    .word  BusFault_Handler
    .word  UsageFault_Handler
    .word  0
    .word  0
    .word  0
    .word  0
    .word  SVC_Handler
    .word  DebugMon_Handler
    .word  0
    .word  PendSV_Handler
    .word  SysTick_Handler

Reset_Handler:
    ldr   sp, =_estack
    bl    SystemInit
    ldr   r0, =_sdata
    ldr   r1, =_edata
    ldr   r2, =_sidata
    movs  r3, #0
    b     CopyDataInit

CopyDataInit:
    cmp   r0, r1
    bge   FillZerobss
    ldr   r4, [r2, r3]
    str   r4, [r0, r3]
    adds  r3, r3, #4
    b     CopyDataInit

FillZerobss:
    ldr   r2, =_sbss
    ldr   r4, =_ebss
    movs  r3, #0
    b     LoopFillZerobss

LoopFillZerobss:
    cmp   r2, r4
    bge   CallMain
    str   r3, [r2]
    adds  r2, r2, #4
    b     LoopFillZerobss

CallMain:
    bl    main
    b     .

.weak NMI_Handler
.thumb_set NMI_Handler,Reset_Handler
.weak HardFault_Handler
.thumb_set HardFault_Handler,Reset_Handler
.weak MemManage_Handler
.thumb_set MemManage_Handler,Reset_Handler
.weak BusFault_Handler
.thumb_set BusFault_Handler,Reset_Handler
.weak UsageFault_Handler
.thumb_set UsageFault_Handler,Reset_Handler
.weak SVC_Handler
.thumb_set SVC_Handler,Reset_Handler
.weak DebugMon_Handler
.thumb_set DebugMon_Handler,Reset_Handler
.weak PendSV_Handler
.thumb_set PendSV_Handler,Reset_Handler
.weak SysTick_Handler
.thumb_set SysTick_Handler,Reset_Handler
EOF

cat > stm32-dht11/Linker/STM32F103C8Tx_FLASH.ld << 'EOF'
ENTRY(Reset_Handler)

_estack = ORIGIN(RAM) + LENGTH(RAM);

MEMORY
{
    RAM    (xrw) : ORIGIN = 0x20000000, LENGTH = 20K
    FLASH  (rx)  : ORIGIN = 0x08000000, LENGTH = 64K
}

SECTIONS
{
    .isr_vector :
    {
        . = ALIGN(4);
        KEEP(*(.isr_vector))
        . = ALIGN(4);
    } >FLASH

    .text :
    {
        . = ALIGN(4);
        *(.text)
        *(.text*)
        *(.glue_7)
        *(.glue_7t)
        KEEP(*(.init))
        KEEP(*(.fini))
        . = ALIGN(4);
        _etext = .;
    } >FLASH

    .rodata :
    {
        . = ALIGN(4);
        *(.rodata)
        *(.rodata*)
        . = ALIGN(4);
    } >FLASH

    .ARM.extab :
    {
        *(.ARM.extab* .gnu.linkonce.armextab.*)
    } >FLASH

    .ARM :
    {
        __exidx_start = .;
        *(.ARM.exidx*)
        __exidx_end = .;
    } >FLASH

    .preinit_array :
    {
        PROVIDE_HIDDEN(__preinit_array_start = .);
        KEEP(*(.preinit_array*))
        PROVIDE_HIDDEN(__preinit_array_end = .);
    } >FLASH

    .init_array :
    {
        PROVIDE_HIDDEN(__init_array_start = .);
        KEEP(*(SORT(.init_array.*)))
        KEEP(*(.init_array*))
        PROVIDE_HIDDEN(__init_array_end = .);
    } >FLASH

    .fini_array :
    {
        PROVIDE_HIDDEN(__fini_array_start = .);
        KEEP(*(SORT(.fini_array.*)))
        KEEP(*(.fini_array*))
        PROVIDE_HIDDEN(__fini_array_end = .);
    } >FLASH

    _sidata = LOADADDR(.data);

    .data :
    {
        . = ALIGN(4);
        _sdata = .;
        *(.data)
        *(.data*)
        . = ALIGN(4);
        _edata = .;
    } >RAM AT> FLASH

    .bss :
    {
        . = ALIGN(4);
        _sbss = .;
        __bss_start__ = _sbss;
        *(.bss)
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        _ebss = .;
        __bss_end__ = _ebss;
    } >RAM

    ._user_heap_stack :
    {
        . = ALIGN(8);
        PROVIDE(end = .);
        PROVIDE(_end = .);
        . = . + 0x400;
        . = ALIGN(8);
    } >RAM

    /DISCARD/ :
    {
        libc.a (*)
        libm.a (*)
        libgcc.a (*)
    }

    .ARM.attributes 0 : { *(.ARM.attributes) }
}
EOF

cat > stm32-dht11/Makefile << 'EOF'
CC      = arm-none-eabi-gcc
AS      = arm-none-eabi-as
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
EOF

echo "========================================="
echo "  Project created successfully!"
echo "========================================="
echo ""
echo "Next steps:"
echo "  1. Download CMSIS headers from ST GitHub:"
echo "     cd stm32-dht11/CMSIS"
echo "     curl -L -o stm32f1xx.h https://raw.githubusercontent.com/STMicroelectronics/cmsis_device_f1/master/Include/stm32f1xx.h"
echo "     curl -L -o stm32f103xb.h https://raw.githubusercontent.com/STMicroelectronics/cmsis_device_f1/master/Include/stm32f103xb.h"
echo "     curl -L -o system_stm32f1xx.h https://raw.githubusercontent.com/STMicroelectronics/cmsis_device_f1/master/Include/system_stm32f1xx.h"
echo "     curl -L -o core_cm3.h https://raw.githubusercontent.com/ARM-software/CMSIS_5/master/CMSIS/Core/Include/core_cm3.h"
echo "     curl -L -o cmsis_gcc.h https://raw.githubusercontent.com/ARM-software/CMSIS_5/master/CMSIS/Core/Include/cmsis_gcc.h"
echo "     curl -L -o cmsis_compiler.h https://raw.githubusercontent.com/ARM-software/CMSIS_5/master/CMSIS/Core/Include/cmsis_compiler.h"
echo "     curl -L -o cmsis_version.h https://raw.githubusercontent.com/ARM-software/CMSIS_5/master/CMSIS/Core/Include/cmsis_version.h"
echo "     curl -L -o mpu_armv7.h https://raw.githubusercontent.com/ARM-software/CMSIS_5/master/CMSIS/Core/Include/mpu_armv7.h"
echo ""
echo "  2. Install ARM GCC toolchain:"
echo "     sudo apt install gcc-arm-none-eabi"
echo ""
echo "  3. Build:"
echo "     cd stm32-dht11 && make"
echo ""
echo "  4. Flash:"
echo "     make flash"
