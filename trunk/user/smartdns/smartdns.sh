#!/bin/sh
# DNS over HTTPS (DoH), based on SmartDNS.
#
# dnsmasq keeps serving the LAN. While DoH is on, it forwards all queries to
# SmartDNS on 127.0.0.1, and SmartDNS sends them encrypted over HTTPS.

bin="/usr/bin/smartdns"
port="6053"
conf="/tmp/smartdns.conf"
# read by dnsmasq if it exists (see start_dns_dhcpd in rc), lost on reboot
dnsmasq_doh="/tmp/dnsmasq.doh"
dnsmasq_user="/etc/storage/dnsmasq/dnsmasq.conf"
ca_file="/etc/ssl/certs/ca-certificates.crt"

log() {
	logger -t "DoH" "$1"
}

# name in the certificate of a known DoH server
doh_name() {
	case "$1" in
	1.1.1.1|1.0.0.1) echo "cloudflare-dns.com" ;;
	8.8.8.8|8.8.4.4) echo "dns.google" ;;
	esac
}

add_server() {
	local name="$(doh_name "$1")"

	[ -z "$name" ] && return
	echo "server-https https://$1/dns-query -host-name $name -http-host $name -tls-host-verify $name"
}

# Without the CA list SmartDNS silently stops checking certificates.
# The list is unpacked in background while the router boots.
wait_ca() {
	local i=0

	while [ $i -lt 10 ] ; do
		[ -s "$ca_file" ] && ! pidof copyscripts.sh >/dev/null && return 0
		sleep 1
		i=$((i+1))
	done
	mkdir -p /etc/ssl
	tar -xzf /etc_ro/certs.tgz -C /etc/ssl
	[ -s "$ca_file" ]
}

# Older firmware saved these lines to the user config
clean_old_conf() {
	grep -q "^server=127.0.0.1#$port$" "$dnsmasq_user" 2>/dev/null || return
	sed -i -e "/^server=127.0.0.1#$port$/d" -e '/^no-resolv$/d' "$dnsmasq_user"
}

make_conf() {
	{
		echo "server-name doh"
		echo "bind 127.0.0.1:$port"
		echo "cache-size 1024"
		echo "cache-persist no"
		echo "speed-check-mode none"
		echo "response-mode fastest-response"
		echo "dualstack-ip-selection no"
		echo "log-level error"
		echo "log-file /tmp/smartdns.log"
		echo "log-size 64K"
		echo "log-num 1"
		echo "ca-file $ca_file"
		add_server "$server1"
		[ "$server2" != "$server1" ] && add_server "$server2"
	} > "$conf"
}

make_dnsmasq_conf() {
	local ntp

	{
		echo "no-resolv"
		echo "server=127.0.0.1#$port"
		# Certificates can't be checked until the clock is set, so the
		# time servers (and only they) are resolved without encryption.
		for ntp in "$(nvram get ntp_server0)" "$(nvram get ntp_server1)" pool.ntp.org ; do
			case "$ntp" in
			""|*[!A-Za-z0-9.-]*) continue ;;
			*[A-Za-z]*) echo "server=/$ntp/$server1" ;;
			esac
		done
	} > "$dnsmasq_doh"
}

kill_smartdns() {
	killall smartdns >/dev/null 2>&1 || return
	sleep 1
	killall -9 smartdns >/dev/null 2>&1
}

start_doh() {
	server1="$(nvram get doh_server1)"
	server2="$(nvram get doh_server2)"
	[ -z "$(doh_name "$server1")" ] && server1="1.1.1.1"
	[ -z "$(doh_name "$server2")" ] && server2="8.8.8.8"

	kill_smartdns
	rm -f "$dnsmasq_doh"
	clean_old_conf

	if wait_ca ; then
		make_conf
		"$bin" -f -c "$conf" -p - >/dev/null 2>&1 &
		sleep 2
		if pidof smartdns >/dev/null ; then
			make_dnsmasq_conf
			log "DNS over HTTPS started ($server1, $server2)"
		else
			log "Failed to start, using the regular DNS servers"
		fi
	else
		log "No CA certificates, using the regular DNS servers"
	fi
	/sbin/restart_dhcpd >/dev/null 2>&1
}

stop_doh() {
	kill_smartdns
	rm -f "$dnsmasq_doh" "$conf"
	clean_old_conf
	# on restart and reboot this is not needed
	if [ "$(nvram get sdns_enable)" != "1" ] ; then
		/sbin/restart_dhcpd >/dev/null 2>&1
		log "DNS over HTTPS stopped"
	fi
}

case "$1" in
start|restart)
	start_doh
	;;
stop)
	stop_doh
	;;
esac
