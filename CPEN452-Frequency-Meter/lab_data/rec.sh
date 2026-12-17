#!/bin/bash
# usage: rec.sh <label> <nominal_Hz> [seconds]
L=$1; F=$2; S=${3:-20}
stty -F /dev/ttyACM0 115200 raw -echo
timeout 2 cat /dev/ttyACM0 > /dev/null
timeout $S cat /dev/ttyACM0 > ~/freq/$L.txt
awk -v f=$F 'BEGIN{nom=f*1e6;mn=1e99;mx=0;n=0;ok=0}
/\| VALID/ && /q=/ { match($0,/q=[0-9]+/); q=substr($0,RSTART+2,RLENGTH-2)+0;
  n++; s+=q; if(q<mn)mn=q; if(q>mx)mx=q;
  e=(q-nom)/nom*100; if(e<0)e=-e; if(e>w)w=e; if(e<=2)ok++ }
END{printf "%s: VALID=%d within2%%=%d min=%.6f Hz max=%.6f Hz mean=%.6f Hz worst_err=%.5f%%\n", "'$L'", n, ok, mn/1e6, mx/1e6, (n?s/n:0)/1e6, w}' ~/freq/$L.txt
tail -n 3 ~/freq/$L.txt
