#!/bin/sh

start_wg() {
	localip="$(nvram get wireguard_localip)"
	privatekey="$(nvram get wireguard_localkey)"
	peerkey="$(nvram get wireguard_peerkey)"
	peerip="$(nvram get wireguard_peerip)"
	logger -t "WIREGUARD" "Starting wireguard"
	ifconfig wg0 down
	ip link del dev wg0
	ip link add dev wg0 type wireguard
	ip link set dev wg0 mtu 1420
	ip addr add $localip dev wg0
	echo "$privatekey" > /tmp/privatekey
	wg set wg0 private-key /tmp/privatekey
	wg set wg0 peer $peerkey persistent-keepalive 25 allowed-ips 0.0.0.0/0 endpoint $peerip
	iptables -t nat -C POSTROUTING -o wg0 -j MASQUERADE 2>/dev/null || \
		iptables -t nat -A POSTROUTING -o wg0 -j MASQUERADE
	ifconfig wg0 up
}


stop_wg() {
	ifconfig wg0 down
	ip link del dev wg0
	logger -t "WIREGUARD" "Stopping wireguard"
	}


is_wg_key() {
	echo "$1" | grep -qE '^[A-Za-z0-9+/]{43}=$'
}

# WireGuard server (wg1). Firewall and NAT rules are created by rc (firewall_ex.c)
start_wgs() {
	local addr port key keyfile net i pip pkey

	stop_wgs

	# no routing in AP mode
	[ "$(nvram get sw_mode)" = "3" ] && return 0

	addr="$(nvram get wgs_addr)"
	port="$(nvram get wgs_port)"
	key="$(nvram get wgs_key)"

	if ! is_wg_key "$key" ; then
		logger -t "WIREGUARD" "Server not started: invalid private key"
		return 1
	fi

	logger -t "WIREGUARD" "Starting wireguard server"
	keyfile="/tmp/wgs_privatekey"
	( umask 077; echo "$key" > "$keyfile" )
	ip link add dev wg1 type wireguard
	if ! wg set wg1 listen-port "${port:-51820}" private-key "$keyfile" ; then
		logger -t "WIREGUARD" "Server not started: invalid configuration"
		rm -f "$keyfile"
		stop_wgs
		return 1
	fi
	rm -f "$keyfile"

	net="${addr%.*}"
	i=0
	while [ $i -lt 8 ] ; do
		pkey="$(nvram get wgs_peer_key_$i)"
		pip="$(nvram get wgs_peer_ip_$i)"
		if [ -n "$pip" ] && is_wg_key "$pkey" ; then
			wg set wg1 peer "$pkey" allowed-ips "$net.$pip/32" || \
				logger -t "WIREGUARD" "Server: unable to add client $((i+1))"
		fi
		i=$((i+1))
	done

	ip addr add "$addr/24" dev wg1
	# 1412 also fits into PPPoE (1492) with IPv6 transport
	ip link set dev wg1 mtu 1412 up
}

stop_wgs() {
	[ -d /sys/class/net/wg1 ] || return 0
	ip link del dev wg1
	logger -t "WIREGUARD" "Stopping wireguard server"
}

case $1 in
start)
	[ "$(nvram get wireguard_enable)" = "1" ] && start_wg
	[ "$(nvram get wgs_enable)" = "1" ] && start_wgs
	;;
stop)
	stop_wg
	stop_wgs
	;;
start_client)
	start_wg
	;;
start_server)
	start_wgs
	;;
*)
	echo "check"
	#exit 0
	;;
esac
