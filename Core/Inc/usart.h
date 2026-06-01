#ifndef USART_H
#define USART_H

#include "stm32f103xb.h"

void USART1_Init(void);
void USART1_SendChar(char ch);
void USART1_SendString(const char *str);
void USART1_Printf(const char *fmt, ...);

#endif
