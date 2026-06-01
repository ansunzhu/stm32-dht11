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
