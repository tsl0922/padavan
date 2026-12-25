#!/bin/sh
#===================================================================
#chongshengB 20200319

NAME=shadowsocksr

log() {
	logger -t "$NAME" "$@"
	echo "$(date "+%Y-%m-%d %H:%M:%S") $@" >> "/tmp/ssrplus.log"
}

start_link() {
	log "Running the subscription script... please wait..."
	grep -v '^#' /etc/storage/ss_dlink.sh | grep -v "^$" > /tmp/dlist.txt
	dbus list ssconf_basic_json | cut -d '_' -f 4 | cut -d '=' -f 1 > /tmp/dlinkold.txt
	lua /etc_ro/ss/dlink.lua
	mtd_storage.sh save >/dev/null 2>&1
}

reset_link() {
	confs=`dbus list ssconf_basic_ | cut -d "=" -f 1`
	log "Stopping ShadowSocksR Plus+..."
	/usr/bin/shadowsocks.sh stop 
	log "Deleting subscription nodes..."
	for conf in $confs
	do
		dbus remove $conf
	done
	nvram set ss_enable=0
	nvram set global_server="nil"
	nvram set udp_relay_server="nil"
	log "Subscription node file reset, please refresh the page..."
	mtd_storage.sh save >/dev/null 2>&1
}

update_link() {
	log "Starting the subscription update script..."
	grep -v '^#' /etc/storage/ss_dlink.sh | grep -v "^$" > /tmp/dlist.txt
	dbus list ssconf_basic_json | cut -d '_' -f 4 | cut -d '=' -f 1 > /tmp/dlinkold.txt
	lua /etc_ro/ss/dlink.lua
	mtd_storage.sh save >/dev/null 2>&1
}

case $1 in
	start)
		start_link
		;;
	reset)
		reset_link
		;;
	update)
		update_link
		;;
	*) 
		;;
esac
