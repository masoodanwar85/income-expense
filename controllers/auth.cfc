component {
    function init(fw) { variables.fw=fw; return this; }
    private string function field(required string key) { return structKeyExists(form,arguments.key) && isSimpleValue(form[arguments.key]) ? form[arguments.key] : ""; }
    private void function signIn(required struct user) {
        sessionRotate();
        session.user=arguments.user;
        session.csrf=lcase(replace(createUUID() & createUUID(),"-","","all"));
        variables.fw.redirect("workspace.default");
    }
    function login(rc) {
        rc.title="Sign in";
        rc.email=field("email");
        if (cgi.request_method!="POST") return;
        var key=hash(cgi.remote_addr);
        var blocked=false;
        lock name="ledger-auth-throttle" type="exclusive" timeout=10 {
            // Bound memory and expire old IP buckets.
            for (var oldKey in application.loginAttempts) if (dateDiff("s",application.loginAttempts[oldKey].started,now())>900) structDelete(application.loginAttempts,oldKey);
            if (!structKeyExists(application.loginAttempts,key)) application.loginAttempts[key]={count=0,started=now()};
            application.loginAttempts[key].count++;
            blocked=application.loginAttempts[key].count>10;
        }
        if (blocked) { rc.error="Too many sign-in attempts. Please wait 15 minutes and try again."; return; }
        try {
            if (len(field("password"))>128 || len(rc.email)>254) throw(type="Tracker.Validation",message="Email or password is incorrect.");
            var user=application.ledger.authenticate(rc.email,field("password"));
            lock name="ledger-auth-throttle" type="exclusive" timeout=10 { structDelete(application.loginAttempts,key); }
            signIn(user);
        } catch (Tracker.Validation e) { rc.error=e.message; }
    }
    function logout(rc) {
        structDelete(session,"user");
        sessionRotate();
        session.csrf=lcase(replace(createUUID() & createUUID(),"-","","all"));
        variables.fw.redirect("auth.login");
    }
}
