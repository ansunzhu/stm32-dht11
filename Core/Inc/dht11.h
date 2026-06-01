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
