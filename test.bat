@echo off
cd /d "%~dp0"
call build.bat
if exist out-test rmdir /s /q out-test
mkdir out-test
dir /s /b test\*.java > tests.txt
javac --release 17 -cp out -d out-test @tests.txt
del tests.txt
java -cp out;out-test shortlink.SmokeTest web
