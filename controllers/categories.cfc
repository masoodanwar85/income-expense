component {
    function init(fw) { variables.fw=fw; return this; }
    function default(rc) {
        rc.title="Categories";
        rc.categories=application.ledger.listCategories(rc.user.id);
    }
    function edit(rc) {
        rc.title="New category";
        rc.category={id="",name="",usageCount=0};
        if(structKeyExists(url,"id") && isSimpleValue(url.id) && len(url.id)) {
            rc.category=application.ledger.getCategory(rc.user.id,url.id);
            rc.title="Edit category";
        }
    }
    function save(rc) {
        var id=structKeyExists(form,"id") && isSimpleValue(form.id) ? form.id : "";
        var name=structKeyExists(form,"name") && isSimpleValue(form.name) ? form.name : "";
        // Check a supplied ID before showing validation errors for somebody else's category.
        rc.category=len(id)?application.ledger.getCategory(rc.user.id,id):{id="",name="",usageCount=0};
        try {
            application.ledger.saveCategory(rc.user.id,name,id);
            session.notice=len(id)?"Category updated. Existing transactions use the new name.":"Category created.";
            variables.fw.redirect("categories.default");
        } catch(Tracker.Validation error) {
            rc.category.name=name;
            rc.error=error.message;
            rc.title=len(id)?"Edit category":"New category";
            variables.fw.setView("categories.edit");
        }
    }
    function delete(rc) {
        var id=structKeyExists(form,"id") && isSimpleValue(form.id) ? form.id : "";
        try {
            application.ledger.removeCategory(rc.user.id,id);
            session.notice="Category deleted.";
            variables.fw.redirect("categories.default");
        } catch(Tracker.Validation error) {
            default(rc);
            rc.error=error.message;
            variables.fw.setView("categories.default");
        }
    }
}
