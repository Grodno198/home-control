#include <bsp.h>
#include "stm32time.h"

#ifndef USE_HARDWARE_RTC
#define USE_HARDWARE_RTC 1
#endif

/* UNIX timestamp in milliseconds (JS-style time). */
static volatile union {
  struct {
    uint32_t ms_low;
    uint32_t ms_high;
  };
  uint64_t ms_full;
} __wall_clock, __uptime;

void SysTick_Handler(void)
{
  /* Update time counters by adding SYSTEMTICK_PERIOD_MS each SysTick interrupt.
   * Note that this is an interrupt handler, so we don't need __disable_irq()
   * or mutexes for non-atomic operations with uint64_t. */
  __wall_clock.ms_full += SYSTEMTICK_PERIOD_MS;
  __uptime.ms_full += SYSTEMTICK_PERIOD_MS;
}

/* Return number of milliseconds modulo 2**32 since some moment in past.
 * Caller should handle any overflows (2**32 ms ~~ 49.7 days) on its own. */
uint32_t stm32time_ms32(void)
{
  return __uptime.ms_low;
}

void stm32time_ms_set(uint64_t t)
{
  __disable_irq();
  __wall_clock.ms_full = t;
#if USE_HARDWARE_RTC
  RTC_WaitForLastTask();
  RTC_SetCounter(t / 1000);
#endif /* USE_HARDWARE_RTC */
  __enable_irq();
}

void stm32time_ms_sleep(uint32_t delay)
{
  const uint32_t start = stm32time_ms32();
  while (stm32time_ms32() - start < delay) {
    __WFI();
  }
}

void stm32time_bootstrap(void)
{
#if USE_HARDWARE_RTC
  /* Enable Backup Domain and Power Interface clocks */
  RCC_APB1PeriphClockCmd(RCC_APB1Periph_BKP | RCC_APB1Periph_PWR, ENABLE);
  /* Allow access to Backup Registers */
  PWR_BackupAccessCmd(ENABLE);

  if (BKP_ReadBackupRegister(BKP_DR1) == 0) {
    /* Reset has occured, reinitialize everything */
    BKP_DeInit();
    /* Enable 32.768 kHz external oscillator */
    RCC_LSEConfig(RCC_LSE_ON);
    /* Wait till LSE is ready */
    while (RCC_GetFlagStatus(RCC_FLAG_LSERDY) == RESET) {}
    /* Select the RTC Clock Source */
    RCC_RTCCLKConfig(RCC_RTCCLKSource_LSE);
    /* Enable the RTC Clock */
    RCC_RTCCLKCmd(ENABLE);
    RTC_WaitForLastTask();
    RTC_WaitForSynchro();
    RTC_WaitForLastTask();
    /* Configure RTC prescaler: set RTC period to 1 sec */
    RTC_SetPrescaler(32767); /* RTC period = RTCCLK/RTC_PR = (32.768 KHz)/(32767+1) */
    RTC_WaitForLastTask();
    RTC_SetCounter(0);
    BKP_RTCOutputConfig(BKP_RTCOutputSource_None);
    /* Mark RTC as configured: save flag in BKP_DR1. */
    BKP_WriteBackupRegister(BKP_DR1, 1);
  }
#endif /* USE_HARDWARE_RTC */

  /* SysTick configuration: an interrupt every SYSTEMTICK_PERIOD_MS ms */
  RCC_ClocksTypeDef RCC_Clocks;
  RCC_GetClocksFreq(&RCC_Clocks);
  SysTick_Config(RCC_Clocks.SYSCLK_Frequency / CLOCKS_PER_SEC);

  /* Update the SysTick IRQ priority should be higher than the Ethernet IRQ */
  /* Wall time should be updated during the Ethernet packets processing */
  NVIC_SetPriority(SysTick_IRQn, 1);

#if USE_HARDWARE_RTC
  stm32time_ms_set(RTC_GetCounter() * 1000ULL);
#endif /* USE_HARDWARE_RTC */
}

/* Standard functions. */
/* TODO:
 * http://codereview.stackexchange.com/questions/38275/convert-between-date-time-and-time-stamp-without-using-standard-library-routines
 * http://svn.savannah.nongnu.org/viewvc/trunk/avr-libc/libc/time/mk_gmtime.c?root=avr-libc&view=markup
 * http://svn.savannah.nongnu.org/viewvc/trunk/avr-libc/libc/time/gmtime_r.c?root=avr-libc&view=markup
 */

time_t time(time_t *tloc)
{
  time_t result;
  __disable_irq();
  result = (time_t)(__wall_clock.ms_full / 1000);
  __enable_irq();
  if (tloc)
    *tloc = result;
  return result;
}
