component extends="framework.one" {
    this.name = "Ledger_personal_finance_v2_" & hash(getDirectoryFromPath(getCurrentTemplatePath()));
    this.sessionManagement = true;
    this.sessionTimeout = createTimeSpan(0,0,30,0);
    this.applicationTimeout = createTimeSpan(2,0,0,0);
    this.setClientCookies = true;
    this.sessionCookie = {httpOnly=true, sameSite="Lax", secure=(cgi.https == "on")};
    this.mappings["/framework"] = getDirectoryFromPath(getCurrentTemplatePath()) & "framework";
    variables.framework = {defaultSection="workspace", defaultItem="default", trace=false, reload="__disabledReload", password=createUUID(), diLocations="model"};

    function setupApplication() {
        application.ledger = new model.Ledger(datasource="basDSN");
        application.periods = new model.Period();
        application.workspace = new model.Workspace(datasource="basDSN");
        application.primary = new model.PrimaryIncome(datasource="basDSN");
        application.superannuation = new model.Superannuation(datasource="basDSN");
        application.loginAttempts = {};
    }
    function setupRequest() {
        cfsetting(showdebugoutput=false);
        var rc = request.context;
        cfheader(name="X-Content-Type-Options", value="nosniff");
        cfheader(name="X-Frame-Options", value="DENY");
        cfheader(name="Referrer-Policy", value="same-origin");
        cfheader(name="Cache-Control", value="no-store");
        cfheader(name="Content-Security-Policy", value="default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; base-uri 'self'; form-action 'self'; frame-ancestors 'none'");
        if (!structKeyExists(session,"csrf")) session.csrf = lcase(replace(createUUID() & createUUID(),"-","","all"));
        rc.csrf = session.csrf;
        rc.user = structKeyExists(session,"user") ? duplicate(session.user) : {};
        if (structKeyExists(rc.user,"id")) {
            var freshUser=application.ledger.currentUser(rc.user.id);
            if (!structKeyExists(freshUser,"id") || !structKeyExists(rc.user,"authVersion") || rc.user.authVersion!=freshUser.authVersion) {
                structDelete(session,"user");
                redirect("auth.login");
            }
            rc.user=freshUser;
            session.user=duplicate(freshUser);
        }
        if(structKeyExists(rc.user,"id"))rc.workspace=application.workspace.preferences(rc.user.id);
        rc.error = "";
        rc.notice = structKeyExists(session,"notice") ? session.notice : "";
        structDelete(session,"notice");
        rc.section = listFirst(rc.action,".");
        if (rc.action=="auth.register") fail(404,"Public registration is not available. Contact your Super Admin for an account.");
        if (listFindNoCase("auth.logout,transactions.save,transactions.delete,users.create,profile.password,categories.save,categories.delete,workspace.save,primary.save,primary.delete,superannuation.saveAccount,superannuation.deleteAccount,superannuation.saveSnapshot,superannuation.deleteSnapshot,superannuation.saveMovement,superannuation.deleteMovement,funds.save,funds.delete",rc.action) && cgi.request_method != "POST") fail(405,"This action requires a form submission.");
        if (cgi.request_method == "POST" && (!structKeyExists(form,"csrf") || !isSimpleValue(form.csrf) || compare(form.csrf,session.csrf) != 0)) fail(403,"Your form expired. Reload the page and try again.");
        if (!listFindNoCase("auth.login",rc.action) && !structKeyExists(rc.user,"id")) redirect("auth.login");
        if (structKeyExists(rc.user,"id") && listFindNoCase("auth.login",rc.action)) redirect("workspace.default");
        if (listFindNoCase("users,categories,funds",rc.section) && rc.user.role!="super_admin") fail(403,"Only the Super Admin can manage shared catalogues and users.");
    }
    function fail(required numeric status, required string message) {
        cfsetting(showdebugoutput=false);
        cfheader(statuscode=arguments.status);
        cfcontent(type="text/html; charset=utf-8",reset=true);
        writeOutput('<!doctype html><html lang="en"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Ledger</title><link rel="stylesheet" href="assets/app.css"><body class="error-page"><main class="panel"><h1>' & arguments.status & '</h1><p>' & encodeForHTML(arguments.message) & '</p><a class="button primary" href="index.cfm">Back to Ledger</a></main></body></html>');
        abort;
    }
    function onError(exception,event) {
        var problem=arguments.exception;
        for (var depth=0;depth<10;depth++) {
            if (structKeyExists(problem,"type") && findNoCase("Tracker.Forbidden",problem.type)) fail(403,"Only the Super Admin can manage shared catalogues and users.");
            if (structKeyExists(problem,"type") && findNoCase("Tracker.NotFound",problem.type)) fail(404,"The requested record was not found.");
            if (!structKeyExists(problem,"cause")) break;
            problem=problem.cause;
        }
        writeLog(file="application",type="error",text="Ledger: " & problem.message & " " & problem.detail);
        fail(500,"Something went wrong. Please try again. If this continues, check the ColdFusion application log.");
    }
}
