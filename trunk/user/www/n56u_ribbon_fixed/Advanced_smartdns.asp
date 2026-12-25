<!DOCTYPE html>
<html>
<head>
<title><#Web_Title#> - <#menu5_29#></title>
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

<% smartdns_status(); %>
<% login_state_hook(); %>

$j(document).ready(function() {
	init_itoggle('sdns_enable', change_enable);
});

function initial(){
	show_banner(2);
	show_menu(5,16);
	show_footer();
	showhide_div('adg_tabs', found_app_adguardhome());
	change_enable();
	$("doh_status").innerHTML = smartdns_status() ?
		'<span class="label label-success"><#Running#></span>' :
		'<span class="label label-warning"><#Stopped#></span>';
}

function change_enable(){
	showhide_div('tbl_doh_servers', document.form.sdns_enable[0].checked);
}

function applyRule(){
	if (document.form.doh_server1.value == document.form.doh_server2.value) {
		alert("Please choose two different servers.");
		document.form.doh_server2.focus();
		return;
	}
	showLoading();
	document.form.action_mode.value = " Restart ";
	document.form.current_page.value = "/Advanced_smartdns.asp";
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

	<input type="hidden" name="current_page" value="Advanced_smartdns.asp">
	<input type="hidden" name="next_page" value="">
	<input type="hidden" name="next_host" value="">
	<input type="hidden" name="sid_list" value="SmartdnsConf;">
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
							<h2 class="box_head round_top"><#menu5_29#></h2>
							<div class="round_bottom">
								<div id="adg_tabs" style="display:none">
									<ul class="nav nav-tabs" style="margin-bottom: 10px;">
										<li class="active"><a href="Advanced_smartdns.asp">DNS over HTTPS</a></li>
										<li><a href="Advanced_adguardhome.asp"><#menu5_28#></a></li>
									</ul>
								</div>
								<div class="row-fluid">
									<div id="tabMenu" class="submenuBlock"></div>
									<div class="alert alert-info" style="margin: 10px;">
										DNS over HTTPS (DoH) encrypts the DNS requests of your network, so your Internet provider can't read or change them.
									</div>
									<table width="100%" cellpadding="4" cellspacing="0" class="table" style="margin-bottom: 0px;">
										<tr>
											<th width="40%" style="border-top: 0 none;">DNS over HTTPS</th>
											<td style="border-top: 0 none;">
												<div class="main_itoggle">
													<div id="sdns_enable_on_of">
														<input type="checkbox" id="sdns_enable_fake" <% nvram_match_x("", "sdns_enable", "1", "value=1 checked"); %><% nvram_match_x("", "sdns_enable", "0", "value=0"); %>>
													</div>
												</div>
												<div style="position: absolute; margin-left: -10000px;">
													<input type="radio" value="1" name="sdns_enable" id="sdns_enable_1" <% nvram_match_x("", "sdns_enable", "1", "checked"); %>><#checkbox_Yes#>
													<input type="radio" value="0" name="sdns_enable" id="sdns_enable_0" <% nvram_match_x("", "sdns_enable", "0", "checked"); %>><#checkbox_No#>
												</div>
											</td>
										</tr>
										<tr>
											<th><#running_status#></th>
											<td id="doh_status"></td>
										</tr>
									</table>
									<table width="100%" cellpadding="4" cellspacing="0" class="table" id="tbl_doh_servers" style="display:none; margin-bottom: 0px;">
										<tr>
											<th width="40%">Server 1</th>
											<td>
												<select name="doh_server1" class="input" style="width: 260px">
													<option value="1.1.1.1" <% nvram_match_x("", "doh_server1", "1.1.1.1", "selected"); %>>1.1.1.1 - Cloudflare</option>
													<option value="1.0.0.1" <% nvram_match_x("", "doh_server1", "1.0.0.1", "selected"); %>>1.0.0.1 - Cloudflare (backup)</option>
													<option value="8.8.8.8" <% nvram_match_x("", "doh_server1", "8.8.8.8", "selected"); %>>8.8.8.8 - Google</option>
													<option value="8.8.4.4" <% nvram_match_x("", "doh_server1", "8.8.4.4", "selected"); %>>8.8.4.4 - Google (backup)</option>
												</select>
											</td>
										</tr>
										<tr>
											<th>Server 2</th>
											<td>
												<select name="doh_server2" class="input" style="width: 260px">
													<option value="1.1.1.1" <% nvram_match_x("", "doh_server2", "1.1.1.1", "selected"); %>>1.1.1.1 - Cloudflare</option>
													<option value="1.0.0.1" <% nvram_match_x("", "doh_server2", "1.0.0.1", "selected"); %>>1.0.0.1 - Cloudflare (backup)</option>
													<option value="8.8.8.8" <% nvram_match_x("", "doh_server2", "8.8.8.8", "selected"); %>>8.8.8.8 - Google</option>
													<option value="8.8.4.4" <% nvram_match_x("", "doh_server2", "8.8.4.4", "selected"); %>>8.8.4.4 - Google (backup)</option>
												</select>
											</td>
										</tr>
									</table>
									<table class="table">
										<tr>
											<td>
												<center><input class="btn btn-primary" style="width: 219px" type="button" value="<#CTL_apply#>" onclick="applyRule();" /></center>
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
