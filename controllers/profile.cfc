component {
    function init(fw) { variables.fw=fw; return this; }
    function default(rc) { rc.title="Profile"; }
    function password(rc) {
        default(rc);
        if (!structKeyExists(session,"passwordAttempts") || dateDiff("s",session.passwordAttempts.started,now())>900) session.passwordAttempts={count=0,started=now()};
        session.passwordAttempts.count++;
        if (session.passwordAttempts.count>5) {
            rc.error="Too many password-change attempts. Wait 15 minutes and try again.";
            variables.fw.setView("profile.default");
            return;
        }
        var fields={};
        for (var key in ["currentPassword","password","confirm"]) fields[key]=structKeyExists(form,key) && isSimpleValue(form[key]) ? form[key] : "";
        try {
            var user=application.ledger.changePassword(rc.user.id,fields.currentPassword,fields.password,fields.confirm);
            sessionRotate();
            session.user=user;
            session.csrf=lcase(replace(createUUID() & createUUID(),"-","","all"));
            structDelete(session,"passwordAttempts");
            session.notice="Password changed. Your other sessions have been signed out.";
            variables.fw.redirect("profile.default");
        } catch (Tracker.Validation error) {
            rc.error=error.message;
            variables.fw.setView("profile.default");
        }
    }
}
