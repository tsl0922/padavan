#!/bin/sh
#nvram set ntp_ready=0

mkdir -p /tmp/dnsmasq.dom
logger -t "Creating /tmp/dnsmasq.dom/ to prevent dnsmasq from failing to start"

if [ $(nvram get sdns_enable) = 1 ] ; then
logger -t "Autostart" "Starting DNS over HTTPS"
/usr/bin/smartdns.sh start
fi

# the server does not need a working internet connection to start
if [ "$(nvram get wgs_enable)" = 1 ] ; then
logger -t "Autostart" "Starting wireguard server"
/usr/bin/wireguard.sh start_server
fi

logger -t "Autostart" "Checking whether the router is connected to the internet!"
count=0
while :
do
	ping -c 1 -W 1 -q 223.5.5.5 1>/dev/null 2>&1
	if [ "$?" == "0" ]; then
		break
	fi
	sleep 5
	ping -c 1 -W 1 -q baidu.com 1>/dev/null 2>&1
	if [ "$?" == "0" ]; then
		break
	fi
	sleep 5
	count=$((count+1))
	if [ $count -gt 18 ]; then
		break
	fi
done

if [ $(nvram get pppoemwan_enable) = 1 ] ; then
sleep 20
fi

if [ $(nvram get adbyby_enable) = 1 ] ; then
logger -t "Autostart" "Starting adbyby plus+"
/usr/bin/adbyby.sh start
fi

if [ $(nvram get aliddns_enable) = 1 ] ; then
logger -t "Autostart" "Starting aliddns"
/usr/bin/aliddns.sh start
fi

if [ $(nvram get ss_enable) = 1 ] ; then
logger -t "Autostart" "Starting the proxy (Shadowsocks)"
/usr/bin/shadowsocks.sh start
fi

if [ $(nvram get adg_enable) = 1 ] ; then
logger -t "Autostart" "Starting adguardhome"
/usr/bin/adguardhome.sh start
fi

if [ $(nvram get zerotier_enable) = 1 ] ; then
logger -t "Autostart" "Starting zerotier"
/usr/bin/zerotier.sh start
fi

if [ $(nvram get ddnsto_enable) = 1 ] ; then
logger -t "Autostart" "Starting ddnsto"
/usr/bin/ddnsto.sh start
fi

if [ $(nvram get aliyundrive_enable) = 1 ] ; then
logger -t "Autostart" "Starting Aliyun Drive"
/usr/bin/aliyundrive-webdav.sh start
fi

if [ $(nvram get wireguard_enable) = 1 ] ; then
logger -t "Autostart" "Starting wireguard"
/usr/bin/wireguard.sh start_client
fi

if [ $(nvram get sqm_enable) = 1 ] ; then
logger -t "Autostart" "Starting SQM QOS"
/usr/lib/sqm/run.sh
fi

if [ $(nvram get frpc_enable) = 1 ] ; then
logger -t "Autostart" "Starting frp client"
/usr/bin/frp.sh start
fi
