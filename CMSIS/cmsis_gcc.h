#ifndef __CMSIS_GCC_H
#define __CMSIS_GCC_H

#include <stdint.h>

#ifndef   __STATIC_INLINE
  #define __STATIC_INLINE     static inline __attribute__((always_inline))
#endif
#ifndef   __STATIC_FORCEINLINE
  #define __STATIC_FORCEINLINE  __attribute__((always_inline)) static inline
#endif
#ifndef   __NO_RETURN
  #define __NO_RETURN         __attribute__((noreturn))
#endif
#ifndef   __USED
  #define __USED              __attribute__((used))
#endif
#ifndef   __WEAK
  #define __WEAK              __attribute__((weak))
#endif
#ifndef   __PACKED
  #define __PACKED            __attribute__((packed))
#endif
#ifndef   __PACKED_STRUCT
  #define __PACKED_STRUCT     struct __attribute__((packed))
#endif
#ifndef   __UNALIGNED_UINT32
  __PACKED_STRUCT T_UINT32 { uint32_t v; };
  #define __UNALIGNED_UINT32(x) (((struct T_UINT32 *)(x))->v)
#endif
#ifndef   __ALIGNED
  #define __ALIGNED(x)        __attribute__((aligned(x)))
#endif
#ifndef   __COMPILER_BARRIER
  #define __COMPILER_BARRIER() __asm volatile("" ::: "memory")
#endif

__attribute__((always_inline)) static inline void __enable_irq(void)
{
    __asm volatile ("cpsie i" : : : "memory");
}

__attribute__((always_inline)) static inline void __disable_irq(void)
{
    __asm volatile ("cpsid i" : : : "memory");
}

__attribute__((always_inline)) static inline uint32_t __get_CONTROL(void)
{
    uint32_t result;
    __asm volatile ("MRS %0, control" : "=r" (result));
    return result;
}

__attribute__((always_inline)) static inline void __set_CONTROL(uint32_t control)
{
    __asm volatile ("MSR control, %0" : : "r" (control) : "memory");
}

__attribute__((always_inline)) static inline uint32_t __get_PSP(void)
{
    uint32_t result;
    __asm volatile ("MRS %0, psp" : "=r" (result));
    return result;
}

__attribute__((always_inline)) static inline void __set_PSP(uint32_t topOfProcStack)
{
    __asm volatile ("MSR psp, %0" : : "r" (topOfProcStack) : "memory");
}

__attribute__((always_inline)) static inline uint32_t __get_MSP(void)
{
    uint32_t result;
    __asm volatile ("MRS %0, msp" : "=r" (result));
    return result;
}

__attribute__((always_inline)) static inline void __set_MSP(uint32_t topOfMainStack)
{
    __asm volatile ("MSR msp, %0" : : "r" (topOfMainStack) : "memory");
}

__attribute__((always_inline)) static inline uint32_t __get_PRIMASK(void)
{
    uint32_t result;
    __asm volatile ("MRS %0, primask" : "=r" (result));
    return result;
}

__attribute__((always_inline)) static inline void __set_PRIMASK(uint32_t priMask)
{
    __asm volatile ("MSR primask, %0" : : "r" (priMask) : "memory");
}

__attribute__((always_inline)) static inline uint32_t __get_BASEPRI(void)
{
    uint32_t result;
    __asm volatile ("MRS %0, basepri" : "=r" (result));
    return result;
}

__attribute__((always_inline)) static inline void __set_BASEPRI(uint32_t value)
{
    __asm volatile ("MSR basepri, %0" : : "r" (value) : "memory");
}

__attribute__((always_inline)) static inline void __enable_fault_irq(void)
{
    __asm volatile ("cpsie f" : : : "memory");
}

__attribute__((always_inline)) static inline void __disable_fault_irq(void)
{
    __asm volatile ("cpsid f" : : : "memory");
}

__attribute__((always_inline)) static inline uint32_t __get_FAULTMASK(void)
{
    uint32_t result;
    __asm volatile ("MRS %0, faultmask" : "=r" (result));
    return result;
}

__attribute__((always_inline)) static inline void __set_FAULTMASK(uint32_t faultMask)
{
    __asm volatile ("MSR faultmask, %0" : : "r" (faultMask) : "memory");
}

__attribute__((always_inline)) static inline uint32_t __REV(uint32_t value)
{
    return __builtin_bswap32(value);
}

__attribute__((always_inline)) static inline uint16_t __REV16(uint16_t value)
{
    return __builtin_bswap16(value);
}

__attribute__((always_inline)) static inline int32_t __REVSH(int32_t value)
{
    return (int16_t)__builtin_bswap16((uint16_t)value);
}

__attribute__((always_inline)) static inline uint32_t __RBIT(uint32_t value)
{
    uint32_t result;
    __asm volatile ("rbit %0, %1" : "=r" (result) : "r" (value));
    return result;
}

__attribute__((always_inline)) static inline uint8_t __CLZ(uint32_t value)
{
    return (uint8_t)__builtin_clz(value);
}

#define __NOP()             __asm volatile ("nop")
#define __WFI()             __asm volatile ("wfi")
#define __WFE()             __asm volatile ("wfe")
#define __SEV()             __asm volatile ("sev")
#define __ISB()             __asm volatile ("isb" ::: "memory")
#define __DSB()             __asm volatile ("dsb" ::: "memory")
#define __DMB()             __asm volatile ("dmb" ::: "memory")

#define __LDREXB(addr)      ({ uint8_t _r; __asm volatile ("ldrexb %0, [%1]" : "=r" (_r) : "r" (addr)); _r; })
#define __LDREXH(addr)      ({ uint16_t _r; __asm volatile ("ldrexh %0, [%1]" : "=r" (_r) : "r" (addr)); _r; })
#define __LDREXW(addr)      ({ uint32_t _r; __asm volatile ("ldrex %0, [%1]" : "=r" (_r) : "r" (addr)); _r; })
#define __STREXB(val, addr) ({ uint32_t _r; __asm volatile ("strexb %0, %2, [%1]" : "=r" (_r) : "r" (addr), "r" (val)); _r; })
#define __STREXH(val, addr) ({ uint32_t _r; __asm volatile ("strexh %0, %2, [%1]" : "=r" (_r) : "r" (addr), "r" (val)); _r; })
#define __STREXW(val, addr) ({ uint32_t _r; __asm volatile ("strex %0, %2, [%1]" : "=r" (_r) : "r" (addr), "r" (val)); _r; })

__attribute__((always_inline)) static inline void __BKPT(uint32_t value)
{
    __asm volatile ("bkpt %0" : : "i"(value));
}

#endif
