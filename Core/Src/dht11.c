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
    while (DHT11_ReadPin() && timeout < 100) {
        timeout++;
        delay_us(1);
    }
    if (timeout >= 100) return DHT11_ERROR;

    timeout = 0;
    while (!DHT11_ReadPin() && timeout < 100) {
        timeout++;
        delay_us(1);
    }
    if (timeout >= 100) return DHT11_ERROR;

    timeout = 0;
    while (DHT11_ReadPin() && timeout < 100) {
        timeout++;
        delay_us(1);
    }
    if (timeout >= 100) return DHT11_ERROR;

    return DHT11_OK;
}

static uint8_t DHT11_ReadByte(void)
{
    uint8_t i, byte = 0;

    for (i = 0; i < 8; i++) {
        uint8_t timeout = 0;
        while (!DHT11_ReadPin() && timeout < 100) {
            timeout++;
            delay_us(1);
        }

        delay_us(30);

        if (DHT11_ReadPin()) {
            byte |= (1 << (7 - i));
            timeout = 0;
            while (DHT11_ReadPin() && timeout < 100) {
                timeout++;
                delay_us(1);
            }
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
