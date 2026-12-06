#!/usr/bin/env sh
# Builds if needed, then starts ShortLink. Extra arguments are passed to the server, e.g. ./run.sh --http-port 9000
cd "$(dirname "$0")"
[ -d out ] || ./build.sh
exec java -cp out shortlink.Main "$@"
