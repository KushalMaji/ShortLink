#!/usr/bin/env sh
# Builds and runs the end-to-end smoke test.
set -e
cd "$(dirname "$0")"
./build.sh
rm -rf out-test && mkdir -p out-test
javac --release 17 -cp out -d out-test test/shortlink/*.java
java -cp out:out-test shortlink.SmokeTest web
