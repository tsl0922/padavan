#!/bin/sh
#from hiboy
killall frpc frps
mkdir -p /tmp/frp
#The script below runs after frp is enabled
#frp project and guide: https://github.com/fatedier/frp/blob/master/README.md
#Change the token, it is used to authenticate client connections
# IP lookup: http://119.29.29.29/d?dn=github.com

cat > "/tmp/frp/myfrpc.ini" <<-\EOF
# ==========Client configuration: ==========
[common]
server_addr = 1192.0.0.3
server_port = 7000
token = 12345

#log_file = /dev/null
#log_level = info
#log_max_days = 3

[web]
remote_port = 6000
type = http
local_ip = 192.168.2.1
local_port = 80
subdomain = test
#host_header_rewrite = the domain you actually use on the LAN. It may differ from the public one. If they are the same, leave this out
# ====================
EOF

#Open the WAN port manually in [WAN - Port Forwarding (UPnP)]
cat > "/tmp/frp/myfrps.ini" <<-\EOF
# ==========Server configuration: ==========
[common]
bind_port = 7000
dashboard_port = 7500
# dashboard username and password, both default to admin
dashboard_user = admin
dashboard_pwd = admin
vhost_http_port = 88
token = 12345
subdomain_host = frps.com
max_pool_count = 50
#log_file = /dev/null
#log_level = info
#log_max_days = 3
# ====================
EOF

#Start:
frpc_enable=`nvram get frpc_enable`
frps_enable=`nvram get frps_enable`
if [ "$frpc_enable" = "1" ] ; then
    frpc -c /tmp/frp/myfrpc.ini 2>&1 &
fi
if [ "$frps_enable" = "1" ] ; then
    frps -c /tmp/frp/myfrps.ini 2>&1 &
fi
 