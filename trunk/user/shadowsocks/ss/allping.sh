#!/bin/sh
num=1
dbus list ssconf_basic_json | cut -d '_' -f 4 | cut -d '=' -f 1 > /tmp/dlinkping.txt
logger -t "SS" "Pinging all nodes, CPU usage may rise briefly..."
while read line
do
if [ "$num" != "20" ]; then
/etc_ro/ss/ping.sh $line >/dev/null 2>&1 &
else
sleep 10
num=1
fi
num=`expr $num + 1`
done < /tmp/dlinkping.txt
logger -t "SS" "All nodes pinged. Latency and packet loss are for reference only, actual connection speed is what counts!"