openocd -s /usr/share/openocd/scripts -f interface/stlink.cfg -c "set CPUTAPID 0x2ba01477" -f target/stm32f1x.cfg -c "program output.elf reset exit"
