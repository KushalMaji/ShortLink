#!/usr/bin/env sh
# TCP client. No arguments opens a prompt; or pass one command, e.g. ./client.sh SHORTEN https://example.com
cd "$(dirname "$0")"
[ -d out ] || ./build.sh
exec java -cp out shortlink.ShortLinkClient "$@"
