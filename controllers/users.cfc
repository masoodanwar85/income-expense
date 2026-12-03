component {
    function init(fw) { variables.fw=fw; return this; }
    function default(rc) {
        rc.title="Users";
        rc.users=application.ledger.listUsers(rc.user.id);
        rc.newUser={name="",email=""};
    }
    function create(rc) {
        default(rc);
        var fields={};
        for (var key in ["name","email","password","confirm"]) fields[key]=structKeyExists(form,key) && isSimpleValue(form[key]) ? form[key] : "";
        rc.newUser={name=fields.name,email=fields.email};
        try {
            application.ledger.createUser(rc.user.id,fields.name,fields.email,fields.password,fields.confirm);
            session.notice="User created. Share their initial password privately; they can change it from Profile.";
            variables.fw.redirect("users.default");
        } catch (Tracker.Validation error) {
            rc.error=error.message;
            variables.fw.setView("users.default");
        }
    }
}
