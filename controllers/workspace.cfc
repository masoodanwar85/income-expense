component {
    function init(fw){variables.fw=fw;return this;}
    function default(rc){
        var routes={gig="main.default",primary="primary.default",super="superannuation.default"};
        variables.fw.redirect(routes[rc.workspace.defaultModule]);
    }
    function settings(rc){rc.title="Workspace";rc.settings=duplicate(rc.workspace);}
    function save(rc){
        var fields={};
        for(var key in ["gigEnabled","primaryEnabled","superEnabled","defaultModule"])fields[key]=structKeyExists(form,key) && isSimpleValue(form[key])?form[key]:"0";
        try{
            application.workspace.save(rc.user.id,fields);
            session.notice="Workspace preferences saved. Your records have been kept.";
            variables.fw.redirect("workspace.settings");
        }catch(Tracker.Validation error){
            settings(rc);rc.error=error.message;variables.fw.setView("workspace.settings");
        }
    }
}
