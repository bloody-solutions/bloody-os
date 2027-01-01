@echo off
cd /d "%~dp0"
qemu-system-x86_64.exe -machine pc -m 64M -nic none -monitor none -drive file=boot/bloody-os.img,format=raw,if=ide,snapshot=on -boot c -display none -serial stdio
if errorlevel 1 pause
