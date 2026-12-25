<!DOCTYPE html>
<html>
<head>
<title><#Web_Title#> - <#menu5_35#></title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="-1">

<link rel="shortcut icon" href="images/favicon.ico">
<link rel="icon" href="images/favicon.png">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/bootstrap.min.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/main.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/engage.itoggle.css">

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/bootstrap/js/bootstrap.min.js"></script>
<script type="text/javascript" src="/bootstrap/js/engage.itoggle.min.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/itoggle.js"></script>
<script type="text/javascript" src="/client_function.js"></script>
<script type="text/javascript" src="/popup.js"></script>
<script type="text/javascript" src="/help.js"></script>
<script type="text/javascript" src="/help_b.js"></script>
<script>
var $j = jQuery.noConflict();

$j(document).ready(function() {
	
	init_itoggle('wgs_enable');

});

</script>
<script>

<% login_state_hook(); %>


function initial(){
	show_banner(2);
	show_menu(5,17,0);
	showmenu();
	show_footer();
	init_wgs();

}
function showmenu(){
showhide_div('allink', found_app_aliddns());
showhide_div('zelink', found_app_zerotier());
showhide_div('ddlink', found_app_ddnsto());
}

var WGS_PEERS = 8;
var lan_ip = '<% nvram_get_x("", "lan_ipaddr"); %>';
var lan_mask = '<% nvram_get_x("", "lan_netmask"); %>';
var vpns_net = '<% nvram_get_x("", "vpns_vnet"); %>';
var ddns_on = '<% nvram_get_x("", "ddns_enable_x"); %>';
var ddns_host = '<% nvram_get_x("", "ddns_hostname_x"); %>';
var conf_name = 'wireguard';

/* Curve25519 key generation (RFC 7748), private keys of clients never leave the browser */
function x25519_base(priv){
	var P = (BigInt(1) << BigInt(255)) - BigInt(19);
	var ZERO = BigInt(0), ONE = BigInt(1), A24 = BigInt(121665);
	function mod(a){ var r = a % P; return r < ZERO ? r + P : r; }
	function inv(a){
		var r = ONE, e = P - BigInt(2);
		a = mod(a);
		while (e > ZERO){
			if (e & ONE) r = mod(r * a);
			a = mod(a * a);
			e >>= ONE;
		}
		return r;
	}
	var i, k = ZERO, b = priv.slice(0);
	b[0] &= 248; b[31] &= 127; b[31] |= 64;
	for (i = 31; i >= 0; i--)
		k = (k << BigInt(8)) + BigInt(b[i]);
	var x1 = BigInt(9), x2 = ONE, z2 = ZERO, x3 = x1, z3 = ONE, swap = ZERO, t;
	for (i = 254; i >= 0; i--){
		var kt = (k >> BigInt(i)) & ONE;
		if (swap != kt){ t = x2; x2 = x3; x3 = t; t = z2; z2 = z3; z3 = t; }
		swap = kt;
		var A = mod(x2 + z2), AA = mod(A * A), B = mod(x2 - z2), BB = mod(B * B), E = mod(AA - BB);
		var DA = mod((x3 - z3) * A), CB = mod((x3 + z3) * B);
		x3 = mod(DA + CB); x3 = mod(x3 * x3);
		z3 = mod(DA - CB); z3 = mod(x1 * mod(z3 * z3));
		x2 = mod(AA * BB);
		z2 = mod(E * (AA + mod(A24 * E)));
	}
	if (swap == ONE){ x2 = x3; z2 = z3; }
	var u = mod(x2 * inv(z2)), out = [];
	for (i = 0; i < 32; i++){
		out.push(Number(u & BigInt(255)));
		u >>= BigInt(8);
	}
	return out;
}

function to_b64(bytes){
	return btoa(String.fromCharCode.apply(null, bytes));
}

function from_b64(s){
	var i, r = [], d = atob(s);
	for (i = 0; i < d.length; i++)
		r.push(d.charCodeAt(i));
	return r;
}

function is_wg_key(s){
	return /^[A-Za-z0-9+\/]{42}[AEIMQUYcgkosw048]=$/.test(s);
}

function browser_ok(){
	if (window.BigInt && window.crypto && window.crypto.getRandomValues)
		return true;
	alert("This browser is too old to generate keys.");
	return false;
}

function new_private_key(){
	var i, r = [], a = new Uint8Array(32);
	window.crypto.getRandomValues(a);
	for (i = 0; i < 32; i++)
		r.push(a[i]);
	r[0] &= 248; r[31] &= 127; r[31] |= 64;
	return to_b64(r);
}

function public_key(priv){
	return to_b64(x25519_base(from_b64(priv)));
}

function el(id){
	return document.getElementById(id);
}

function val(id){
	return el(id).value.replace(/^\s+|\s+$/g, '');
}

function fail(id, msg){
	alert(msg);
	el(id).focus();
	return false;
}

function is_ip4(s){
	var i, m = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(s);
	if (!m)
		return false;
	for (i = 1; i <= 4; i++)
		if (parseInt(m[i], 10) > 255)
			return false;
	return true;
}

function ip_num(s){
	var p = s.split('.');
	return ((p[0] << 24) | (p[1] << 16) | (p[2] << 8) | p[3]) >>> 0;
}

function num_ip(n){
	return [n >>> 24, (n >>> 16) & 255, (n >>> 8) & 255, n & 255].join('.');
}

function mask_bits(m){
	var n = ip_num(m), c = 0;
	while (n){ c += n & 1; n >>>= 1; }
	return c;
}

function net_prefix(ip){
	return ip.substring(0, ip.lastIndexOf('.') + 1);
}

function show_public_key(){
	var k = val('wgs_key');
	el('wgs_pub').value = (window.BigInt && is_wg_key(k)) ? public_key(k) : '';
}

function show_net(){
	var ip = val('wgs_addr');
	$j('.wgs_net').text(is_ip4(ip) ? net_prefix(ip) : '');
}

function init_wgs(){
	if (val('wgs_host') == '' && ddns_on == '1')
		el('wgs_host').value = ddns_host;
	$j('#wgs_addr').change(show_net);
	show_net();
	show_public_key();
}

function generate_server_key(){
	if (!browser_ok())
		return;
	if (val('wgs_key') != '' && !confirm("Existing clients will stop working until they get the new public key. Continue?"))
		return;
	el('wgs_key').value = new_private_key();
	show_public_key();
}

function valid_server(){
	var ip = val('wgs_addr'), port = val('wgs_port'), host;
	if (!/^\d+$/.test(port) || port < 1 || port > 65535)
		return fail('wgs_port', "Invalid port.");
	host = is_ip4(ip) ? (ip_num(ip) & 255) : 0;
	if (host < 1 || host > 254)
		return fail('wgs_addr', "Invalid server VPN IP.");
	/* compare using the wider of both subnets */
	var m = (ip_num(lan_mask) & ip_num('255.255.255.0')) >>> 0;
	if (((ip_num(ip) & m) >>> 0) == ((ip_num(lan_ip) & m) >>> 0))
		return fail('wgs_addr', "The VPN subnet must differ from the LAN subnet.");
	if (is_ip4(vpns_net) && net_prefix(ip) == net_prefix(vpns_net))
		return fail('wgs_addr', "This subnet is already used by the VPN Server page.");
	if (!is_wg_key(val('wgs_key')))
		return fail('wgs_key', "Invalid server private key. Press Generate to create one.");
	return true;
}

function valid_client_ip(n){
	var i, ip = val('wgs_peer_ip_' + n);
	if (!/^[1-9]\d{0,2}$/.test(ip) || ip > 254)
		return fail('wgs_peer_ip_' + n, "Invalid client IP (1-254).");
	if (ip == (ip_num(val('wgs_addr')) & 255))
		return fail('wgs_peer_ip_' + n, "This IP is used by the server.");
	for (i = 0; i < WGS_PEERS; i++)
		if (i != n && val('wgs_peer_key_' + i) != '' && val('wgs_peer_ip_' + i) == ip)
			return fail('wgs_peer_ip_' + n, "Duplicate client IP.");
	return true;
}

function valid_name(n){
	if (/^[A-Za-z0-9_. \-]*$/.test(val('wgs_peer_name_' + n)))
		return true;
	return fail('wgs_peer_name_' + n, "Use only latin letters, digits, space, dot, dash and underscore.");
}

function free_client_ip(){
	var i, ip, used = {};
	used[ip_num(val('wgs_addr')) & 255] = 1;
	for (i = 0; i < WGS_PEERS; i++)
		used[val('wgs_peer_ip_' + i)] = 1;
	for (ip = 2; used[ip]; ip++);
	return ip;
}

function create_client(n){
	var priv, host, allowed, access, net, lan_net;
	if (!browser_ok() || !valid_server() || !valid_name(n))
		return;
	host = val('wgs_host');
	if (!/^[A-Za-z0-9.\-]+$/.test(host)){
		fail('wgs_host', "Enter the DDNS name or WAN IP that clients will connect to.");
		return;
	}
	if (val('wgs_peer_key_' + n) != '' && !confirm("Replace the key of this client?"))
		return;
	if (val('wgs_peer_ip_' + n) == '')
		el('wgs_peer_ip_' + n).value = free_client_ip();
	if (!valid_client_ip(n))
		return;
	if (val('wgs_peer_name_' + n) == '')
		el('wgs_peer_name_' + n).value = 'client' + (n + 1);

	priv = new_private_key();
	el('wgs_peer_key_' + n).value = public_key(priv);

	access = val('wgs_access');
	net = net_prefix(val('wgs_addr'));
	lan_net = num_ip((ip_num(lan_ip) & ip_num(lan_mask)) >>> 0) + '/' + mask_bits(lan_mask);
	allowed = (access == '1') ? lan_net + ', ' + net + '0/24' : '0.0.0.0/0';

	el('wgs_conf').value = [
		'[Interface]',
		'PrivateKey = ' + priv,
		'Address = ' + net + val('wgs_peer_ip_' + n) + '/32',
		'DNS = ' + lan_ip,
		'MTU = 1412',
		'',
		'[Peer]',
		'PublicKey = ' + public_key(val('wgs_key')),
		'Endpoint = ' + host + ':' + val('wgs_port'),
		'AllowedIPs = ' + allowed,
		'PersistentKeepalive = 25',
		''].join('\n');
	conf_name = val('wgs_peer_name_' + n).replace(/[^A-Za-z0-9_\-]/g, '_').substring(0, 15);
	el('wgs_conf_row').style.display = '';
	el('wgs_conf').focus();
}

function clear_client(n){
	el('wgs_peer_name_' + n).value = '';
	el('wgs_peer_ip_' + n).value = '';
	el('wgs_peer_key_' + n).value = '';
}

function download_conf(){
	var a = document.createElement('a');
	a.href = URL.createObjectURL(new Blob([el('wgs_conf').value], {type: 'application/octet-stream'}));
	a.download = conf_name + '.conf';
	document.body.appendChild(a);
	a.click();
	document.body.removeChild(a);
}

function valid_form(){
	var i, k, keys = {};
	if (document.form.wgs_enable[0].checked && !valid_server())
		return false;
	for (i = 0; i < WGS_PEERS; i++){
		if (!valid_name(i))
			return false;
		k = val('wgs_peer_key_' + i);
		if (k == '')
			continue;
		if (!is_wg_key(k))
			return fail('wgs_peer_key_' + i, "Invalid client public key.");
		if (keys[k])
			return fail('wgs_peer_key_' + i, "Duplicate client public key.");
		keys[k] = 1;
		if (!valid_client_ip(i))
			return false;
	}
	return true;
}

function applyRule(){
	if (!valid_form())
		return;
	$j('#ruleForm input[type=text]').each(function(){
		this.value = $j.trim(this.value);
	});
	showLoading();
	document.form.action_mode.value = " Restart ";
	document.form.current_page.value = "/Advanced_wireguard_srv.asp";
	document.form.next_page.value = "";
	document.form.submit();
}

function done_validating(action){
	refreshpage();
}



</script>
</head>

<body onload="initial();" onunLoad="return unload_body();">

<div class="wrapper">
	<div class="container-fluid" style="padding-right: 0px">
		<div class="row-fluid">
			<div class="span3"><center><div id="logo"></div></center></div>
			<div class="span9" >
				<div id="TopBanner"></div>
			</div>
		</div>
	</div>

	<div id="Loading" class="popup_bg"></div>

	<iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0"></iframe>

	<form method="post" name="form" id="ruleForm" action="/start_apply.htm" target="hidden_frame">

	<input type="hidden" name="current_page" value="Advanced_wireguard_srv.asp">
	<input type="hidden" name="next_page" value="">
	<input type="hidden" name="next_host" value="">
	<input type="hidden" name="sid_list" value="WIREGUARD;">
	<input type="hidden" name="group_id" value="">
	<input type="hidden" name="action_mode" value="">
	<input type="hidden" name="action_script" value="">


	<div class="container-fluid">
		<div class="row-fluid">
			<div class="span3">
				<!--Sidebar content-->
				<!--=====Beginning of Main Menu=====-->
				<div class="well sidebar-nav side_nav" style="padding: 0px;">
					<ul id="mainMenu" class="clearfix"></ul>
					<ul class="clearfix">
						<li>
							<div id="subMenu" class="accordion"></div>
						</li>
					</ul>
				</div>
			</div>

			<div class="span9">
				<!--Body content-->
				<div class="row-fluid">
					<div class="span12">
						<div class="box well grad_colour_dark_blue">
							<h2 class="box_head round_top"><#menu5_30#> - <#menu5_35#></h2>
							<div class="round_bottom">
							<div>
                            <ul class="nav nav-tabs" style="margin-bottom: 10px;">
								<li id="allink" style="display:none">
                                    <a href="Advanced_aliddns.asp"><#menu5_23_1#></a>
                                </li>
								<li id="zelink" style="display:none">
                                    <a href="Advanced_zerotier.asp"><#menu5_32_1#></a>
                                </li>
								<li id="ddlink" style="display:none">
                                    <a href="Advanced_ddnsto.asp"><#menu5_34_1#></a>
                                </li>
								<li>
                                    <a href="Advanced_wireguard.asp"><#menu5_35_1#></a>
                                </li>
								<li class="active">
                                    <a href="Advanced_wireguard_srv.asp">WireGuard Server</a>
                                </li>
                            </ul>
                        </div>
								<div class="row-fluid">
									<div id="tabMenu" class="submenuBlock"></div>
									<div class="alert alert-info" style="margin: 10px;">
										Lets remote devices connect to this router. A public WAN IP address is required.
									</div>
									<table width="100%" align="center" cellpadding="4" cellspacing="0" class="table">
										<tr>
											<th width="30%" style="border-top: 0 none;">Enable WireGuard server</th>
											<td style="border-top: 0 none;">
													<div class="main_itoggle">
													<div id="wgs_enable_on_of">
														<input type="checkbox" id="wgs_enable_fake" <% nvram_match_x("", "wgs_enable", "1", "value=1 checked"); %><% nvram_match_x("", "wgs_enable", "0", "value=0"); %>  />
													</div>
												</div>
												<div style="position: absolute; margin-left: -10000px;">
													<input type="radio" value="1" name="wgs_enable" id="wgs_enable_1" class="input" value="1" <% nvram_match_x("", "wgs_enable", "1", "checked"); %> /><#checkbox_Yes#>
													<input type="radio" value="0" name="wgs_enable" id="wgs_enable_0" class="input" value="0" <% nvram_match_x("", "wgs_enable", "0", "checked"); %> /><#checkbox_No#>
												</div>
											</td>
										</tr>
										<tr>
											<th width="30%">Listen port (UDP)</th>
											<td><input type="text" class="input" name="wgs_port" id="wgs_port" maxlength="5" style="width: 80px" value="<% nvram_get_x("","wgs_port"); %>" /></td>
										</tr>
										<tr>
											<th width="30%">Server VPN IP (/24 subnet)</th>
											<td><input type="text" class="input" name="wgs_addr" id="wgs_addr" maxlength="15" style="width: 200px" value="<% nvram_get_x("","wgs_addr"); %>" /></td>
										</tr>
										<tr>
											<th width="30%">Server private key</th>
											<td><input type="text" class="input" name="wgs_key" id="wgs_key" maxlength="44" style="width: 330px" value="<% nvram_get_x("","wgs_key"); %>" autocomplete="off" onchange="show_public_key();" /> <input type="button" class="btn" value="Generate" onclick="generate_server_key();" /></td>
										</tr>
										<tr>
											<th width="30%">Server public key</th>
											<td><input type="text" class="input" id="wgs_pub" style="width: 330px" readonly="readonly" /></td>
										</tr>
										<tr>
											<th width="30%">Public address (DDNS name or WAN IP)</th>
											<td><input type="text" class="input" name="wgs_host" id="wgs_host" maxlength="128" style="width: 330px" value="<% nvram_get_x("","wgs_host"); %>" /></td>
										</tr>
										<tr>
											<th width="30%">Clients can access</th>
											<td><select name="wgs_access" id="wgs_access" class="input" style="width: 212px"><option value="0" <% nvram_match_x("", "wgs_access", "0", "selected"); %>>LAN and Internet</option><option value="1" <% nvram_match_x("", "wgs_access", "1", "selected"); %>>LAN only</option><option value="2" <% nvram_match_x("", "wgs_access", "2", "selected"); %>>Internet only</option></select></td>
										</tr>
									</table>
									<table width="100%" align="center" cellpadding="4" cellspacing="0" class="table">
										<tr>
											<th colspan="4" style="background-color: #E3E3E3;">Clients</th>
										</tr>
										<tr>
											<th width="22%">Name</th>
											<th width="16%">VPN IP</th>
											<th>Public key</th>
											<th width="20%"></th>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_0" id="wgs_peer_name_0" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_0"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_0" id="wgs_peer_ip_0" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_0"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_0" id="wgs_peer_key_0" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_0"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(0);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(0);" /></td>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_1" id="wgs_peer_name_1" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_1"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_1" id="wgs_peer_ip_1" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_1"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_1" id="wgs_peer_key_1" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_1"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(1);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(1);" /></td>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_2" id="wgs_peer_name_2" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_2"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_2" id="wgs_peer_ip_2" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_2"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_2" id="wgs_peer_key_2" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_2"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(2);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(2);" /></td>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_3" id="wgs_peer_name_3" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_3"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_3" id="wgs_peer_ip_3" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_3"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_3" id="wgs_peer_key_3" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_3"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(3);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(3);" /></td>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_4" id="wgs_peer_name_4" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_4"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_4" id="wgs_peer_ip_4" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_4"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_4" id="wgs_peer_key_4" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_4"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(4);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(4);" /></td>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_5" id="wgs_peer_name_5" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_5"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_5" id="wgs_peer_ip_5" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_5"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_5" id="wgs_peer_key_5" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_5"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(5);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(5);" /></td>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_6" id="wgs_peer_name_6" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_6"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_6" id="wgs_peer_ip_6" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_6"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_6" id="wgs_peer_key_6" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_6"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(6);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(6);" /></td>
										</tr>
										<tr>
											<td><input type="text" class="input" name="wgs_peer_name_7" id="wgs_peer_name_7" maxlength="32" style="width: 110px" value="<% nvram_get_x("","wgs_peer_name_7"); %>" /></td>
											<td><span class="wgs_net"></span><input type="text" class="input" name="wgs_peer_ip_7" id="wgs_peer_ip_7" maxlength="3" style="width: 35px" value="<% nvram_get_x("","wgs_peer_ip_7"); %>" /></td>
											<td><input type="text" class="input" name="wgs_peer_key_7" id="wgs_peer_key_7" maxlength="44" style="width: 230px" value="<% nvram_get_x("","wgs_peer_key_7"); %>" /></td>
											<td><input type="button" class="btn" value="Create" onclick="create_client(7);" /> <input type="button" class="btn" value="Clear" onclick="clear_client(7);" /></td>
										</tr>
										<tr id="wgs_conf_row" style="display:none">
											<td colspan="4">
												<div class="alert alert-warning">This configuration contains the client's private key and is shown only once. Save it now, then press Apply to activate the client.</div>
												<textarea id="wgs_conf" rows="13" wrap="off" spellcheck="false" readonly="readonly" class="span12" style="font-family:'Courier New'; font-size:12px;"></textarea>
												<input type="button" class="btn" value="Download" onclick="download_conf();" />
											</td>
										</tr>
										<tr>
											<td colspan="4" style="border-top: 0 none;">
												<br />
												<center><input class="btn btn-primary" style="width: 219px" type="button" value="<#CTL_apply#>" onclick="applyRule()" /></center>
											</td>
										</tr>
									</table>

										
								</div>
							</div>
						</div>
					</div>
				</div>
			</div>
		</div>
	</div>

	</form>

	<div id="footer"></div>
</div>
</body>
</html>

