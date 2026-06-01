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

    bl  SystemInit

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
