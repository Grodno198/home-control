/*
  stm32f10x_bldr64k.ld
  Linker script for 64K bootloader for STM32F10x with 256K FLASH, 64K RAM.
  Flash structure: 128 pages, 2K per page.
  Flash layout:
  [0x08000000, 0x08001000) - .isr_vector table
  [0x08001000, 0x08030000) - application area
  [0x08030000, 0x08040000) - bootloader code area

  Provided symbols:
  __app_area_start, __app_area_end - range of addresses for your application,
    bootloader parts reside before __app_area_start and after __app_area_end.
  _stext, _etext - flash area with .text* sections of bootloader.
  __exidx_start, __exidx_end - something for stack unwinding.
  __{preinit,init,fini}_array_{start,end} - something for GCC.
  _sidata - start-of-initialized-data, address in flash where Reset_Handler
    takes default values for initialized static variables (.data* sections).
  _sdata, _edata - RAM address range for .data* sections.
  __bss_start__ = _sbss, __bss_end__ = _ebss = _end = end - RAM address range
    for uninitialized variables. Dynamically managed heap starts at _ebss.
*/

/* User-configurable parameters. */
_Min_Heap_Size = 0;      /* required amount of heap  */
_Min_Stack_Size = 0x800; /* required amount of stack */
_Max_Bootloader_Size = 64K;
_Max_Application_Start = 0x08001000;
/* End of user-configurable parameters, one shouldn't modify anything below. */

/* Entry Point */
ENTRY(Reset_Handler)

/* Specify the memory areas */
MEMORY
{
  FLASH (rx) : ORIGIN = 0x08000000, LENGTH = 256K
  RAM (xrw)  : ORIGIN = 0x20000000, LENGTH = 64K
}

/* Put stack at the end of RAM. */
_estack = ORIGIN(RAM) + LENGTH(RAM);

SECTIONS
{
  /* The startup code goes first into FLASH: */
  .isr_vector : {
    . = ALIGN(4);
    KEEP(*(.isr_vector)) /* Startup code */
    . = ALIGN(2K);
    __app_area_start = .;
  } >FLASH

  /* The program code and initialized data goes into upper pages of FLASH */
  .text (ORIGIN(FLASH) + LENGTH(FLASH) - _Max_Bootloader_Size) : {
    . = ALIGN(2K);
    __app_area_end = .;
    _stext = .;
    *(.text)           /* .text sections (code) */
    *(.text*)          /* .text* sections (code) */
    *(.rodata)         /* .rodata sections (constants, strings, etc.) */
    *(.rodata*)        /* .rodata* sections (constants, strings, etc.) */

    KEEP (*(.init))
    KEEP (*(.fini))

    . = ALIGN(4);
    _etext = .;        /* define a global symbols at end of code */
  } >FLASH

  /* Exception handling and stack unwindning information. */
  .ARM.extab : { *(.ARM.extab* .gnu.linkonce.armextab.*) } >FLASH
  .ARM : {
    __exidx_start = .;
    *(.ARM.exidx* .gnu.linkonce.armexidx.*)
    __exidx_end = .;
  } >FLASH

  .preinit_array : {
    PROVIDE_HIDDEN (__preinit_array_start = .);
    KEEP (*(.preinit_array*))
    PROVIDE_HIDDEN (__preinit_array_end = .);
  } >FLASH
  .init_array : {
    PROVIDE_HIDDEN (__init_array_start = .);
    KEEP (*(SORT(.init_array.*)))
    KEEP (*(.init_array*))
    PROVIDE_HIDDEN (__init_array_end = .);
  } >FLASH
  .fini_array : {
    PROVIDE_HIDDEN (__fini_array_start = .);
    KEEP (*(.fini_array*))
    KEEP (*(SORT(.fini_array.*)))
    PROVIDE_HIDDEN (__fini_array_end = .);
  } >FLASH

  /* used by the startup to initialize data */
  . = ALIGN(4);
  _sidata = .;

  /* Initialized data sections goes into RAM, load LMA copy after code */
  .data : AT (_sidata) {
    _sdata = .;        /* create a global symbol at data start */
    *(.data)           /* .data sections */
    *(.data*)          /* .data* sections */

    . = ALIGN(4);
    _edata = .;        /* define a global symbol at data end */
  } >RAM

  /* Uninitialized data section */
  . = ALIGN(4);
  .bss : {
    /* This is used by the startup in order to initialize the .bss section */
    _sbss = .;         /* define a global symbol at bss start */
    __bss_start__ = _sbss;
    *(.bss)
    *(.bss*)
    *(COMMON)

    . = ALIGN(4);
    _ebss = .;         /* define a global symbol at bss end */
    __bss_end__ = _ebss;
  } >RAM

  PROVIDE (end = _ebss);
  PROVIDE (_end = _ebss);

  /* User_heap_stack section, used to check that there is enough RAM left */
  ._user_heap_stack : {
    . = ALIGN(4);
    . = . + _Min_Heap_Size;
    . = . + _Min_Stack_Size;
    . = ALIGN(4);
  } >RAM

  /* Remove information from the standard libraries */
  /DISCARD/ : {
    libc.a ( * )
    libm.a ( * )
    libgcc.a ( * )
  }
}

ASSERT ((_edata - _sdata + _sidata - _stext) <= _Max_Bootloader_Size, "Not enough space for bootloader!")
ASSERT (__app_area_start <= _Max_Application_Start, "Something is wrong with bootloader's .isr_vectors, app doesn't fit.")
