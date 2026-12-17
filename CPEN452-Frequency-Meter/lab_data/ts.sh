#!/bin/bash
stty -F /dev/ttyACM0 115200 raw -echo
timeout ${2:-40} cat /dev/ttyACM0 | while IFS= read -r l; do echo "$(date +%s.%3N) $l"; done > ~/freq/$1.txt
awk '{v=($0 ~ /\| VALID/)} v!=p {print $1, (v?"VALID":"NOT-VALID"), $2, $3, $4} {p=v}' ~/freq/$1.txt
