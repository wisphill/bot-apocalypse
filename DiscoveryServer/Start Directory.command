#!/bin/sh
cd "$(dirname "$0")" || exit 1
host=$(scutil --get LocalHostName 2>/dev/null) && echo "Directory address for both Macs: http://$host.local:8731"
exec make run PORT=8731
