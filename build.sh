#!/usr/bin/env sh
# Compiles the server and client into ./out (needs JDK 17 or newer).
set -e
cd "$(dirname "$0")"
rm -rf out && mkdir -p out
javac --release 17 -d out src/shortlink/*.java
echo "Build complete: ./out"
