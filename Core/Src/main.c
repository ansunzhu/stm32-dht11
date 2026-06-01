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

void HardFault_Handler(void)
{
    while (1);
}

void MemManage_Handler(void)
{
    while (1);
}

void BusFault_Handler(void)
{
    while (1);
}

void UsageFault_Handler(void)
{
    while (1);
}
