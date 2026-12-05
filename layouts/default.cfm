<cfscript>
isAuth=rc.section=="auth";
function e(value) { return encodeForHTML(toString(value)); }
function a(value) { return encodeForHTMLAttribute(toString(value)); }
function money(value) { return application.ledger.money(value); }
</cfscript>
<cfoutput><!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="theme-color" content="##153f35"><title>#e(rc.title)# · Ledger</title><link rel="stylesheet" href="assets/app.css"><script src="assets/app.js" defer></script></head>
<body class="#isAuth ? 'auth-page' : 'app-page'#">
<cfif isAuth>
#body#
<cfelse>
<aside class="sidebar" id="sidebar">
<a class="brand" href="index.cfm"><span class="brand-mark">l<span>˙</span></span>ledger<span class="brand-dot">.</span></a>
<div class="workspace"><span class="workspace-icon">#e(uCase(left(rc.user.name,1)))#</span><div>Personal workspace<small>Income &amp; expenses</small></div><span class="workspace-lock" aria-label="Private">⌑</span></div>
<p class="nav-label">WORKSPACE</p>
<nav aria-label="Main navigation"><a class="#rc.action=='main.default'?'active':''#" href="index.cfm"><span class="nav-icon">▦</span>Overview</a><a class="#rc.section=='transactions'?'active':''#" href="index.cfm?action=transactions.default"><span class="nav-icon">⇄</span>Transactions</a><a class="#rc.action=='main.reports'?'active':''#" href="index.cfm?action=main.reports"><span class="nav-icon">▥</span>Reports</a><cfif rc.user.role=='super_admin'><a class="#rc.section=='categories'?'active':''#" href="index.cfm?action=categories.default"><span class="nav-icon">◇</span>Categories</a></cfif><a class="#rc.section=='profile'?'active':''#" href="index.cfm?action=profile.default"><span class="nav-icon">◉</span>Profile</a><cfif rc.user.role=='super_admin'><a class="#rc.section=='users'?'active':''#" href="index.cfm?action=users.default"><span class="nav-icon">♧</span>Users</a></cfif></nav>
<div class="sidebar-bottom"><div class="tax-note"><span>✦</span><strong>A little clarity goes a long way.</strong><p>Your income, expenses and GST. All in one place.</p><span class="tax-pill">GST calculated at 10%</span></div><div class="profile"><span class="avatar">#e(uCase(left(rc.user.name,1)))#</span><div><strong>#e(rc.user.name)#</strong><small>#rc.user.role=="super_admin"?"Super Admin":"Personal account"#</small></div><form action="index.cfm?action=auth.logout" method="post"><input type="hidden" name="csrf" value="#a(rc.csrf)#"><button class="icon-button" title="Sign out" aria-label="Sign out">↪</button></form></div></div>
</aside>
<div class="main-shell"><header class="topbar"><button class="menu-button icon-button" aria-label="Toggle navigation" aria-controls="sidebar" aria-expanded="false">☰</button><div class="breadcrumb">Workspace <span>/</span> <strong>#e(rc.title)#</strong></div><div class="topbar-right"><span class="private-badge"><i></i> Private workspace</span><span class="avatar small">#e(uCase(left(rc.user.name,1)))#</span></div></header>
<main id="main-content"><cfif len(rc.notice)><div class="notice" role="status">✓ #e(rc.notice)#</div></cfif>#body#<footer>Made for a clearer financial picture.<span>Ledger · Your personal money space</span></footer></main></div>
</cfif>
</body></html></cfoutput>
