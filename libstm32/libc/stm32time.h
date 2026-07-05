#ifndef __STM32TIME_H
#define __STM32TIME_H

#include <sys/types.h>
#include <stdint.h>

/* Our local stuff. */
#define SYSTEMTICK_PERIOD_MS  1
uint32_t stm32time_ms32(void);
void stm32time_ms_set(uint64_t t);
void stm32time_ms_sleep(uint32_t delay);
void stm32time_bootstrap(void);

/* Stuff from C standard. */
#define CLOCKS_PER_SEC (1000 / SYSTEMTICK_PERIOD_MS)
time_t time(time_t *tloc);

#endif /* __STM32TIME_H */
