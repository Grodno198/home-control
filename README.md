### Problems
Для решения проблемы 
```
Warn : UNEXPECTED idcode: 0x2ba01477
Error: expected 1 of 1: 0x1ba01477
```
создал копией `stm32f1x.cfg` новый файл `/usr/share/openocd/scripts/target/stm32f1x_cs_gd.cfg` и добавил в него
```
# set the CPUTAPID for a specific clone
set CPUTAPID 0x2ba01477
```