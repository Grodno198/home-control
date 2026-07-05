#include <stdint.h>
#include "stm32f10x.h"
#include "stm32f10x_rcc.h"
#include "stm32f10x_gpio.h"

volatile uint32_t systick_counter = 0;

void SysTick_Handler(void) {
    systick_counter++;
}

static void init_systick(void) {
    // Используем SysTick (самый простой для точных задержек)
    // Рекомендую использовать SysTick для простых проектов -
    // он встроен в ядро Cortex-M и не требует дополнительной периферии.
    // Где находится: В ядре процессора
    // Назначение: Системное время
    // Простота использования - специально создан для операционных систем и отсчета времени
    // Настройка SysTick на 1ms
    // При 72MHz: 72000000 / 1000 = 72000
    SysTick_Config(SystemCoreClock / 1000);
}

static void delay_ms(uint32_t ms) {
    uint32_t start = systick_counter;
    while ((systick_counter - start) < ms);
}

int main(void) {
    RCC_APB2PeriphClockCmd(RCC_APB2Periph_GPIOC, ENABLE);
    
    GPIO_InitTypeDef GPIO_InitStructure;
    GPIO_StructInit(&GPIO_InitStructure);
    GPIO_InitStructure.GPIO_Pin = GPIO_Pin_13;
    GPIO_InitStructure.GPIO_Mode = GPIO_Mode_Out_PP;
    GPIO_InitStructure.GPIO_Speed = GPIO_Speed_2MHz;
    GPIO_Init(GPIOC, &GPIO_InitStructure);
    
    init_systick();
    
    while (1) {
        GPIO_SetBits(GPIOC, GPIO_Pin_13);
        delay_ms(500);
        
        GPIO_ResetBits(GPIOC, GPIO_Pin_13);
        delay_ms(500);
    }
}
