component {
    function init(fw) { variables.fw=fw; return this; }
    function default(rc) {
        rc.title="Transactions";
        rc.month=structKeyExists(url,"month") && isSimpleValue(url.month) && reFind("^\d{4}-(0[1-9]|1[0-2])$",url.month) && left(url.month,4)>=1900 && left(url.month,4)<=2100 ? url.month : "";
        rc.type=structKeyExists(url,"type") && isSimpleValue(url.type) && listFind("income,expense",url.type) ? url.type : "";
        rc.search=structKeyExists(url,"search") && isSimpleValue(url.search) ? left(trim(url.search),120) : "";
        rc.records=application.ledger.records(rc.user.id,rc.month,rc.type,rc.search);
        rc.totals=application.ledger.totals(rc.records);
    }
    function edit(rc) {
        rc.title="New transaction";
        rc.categories=application.ledger.categories();
        rc.entry={id="",type="expense",date=dateFormat(now(),"yyyy-mm-dd"),description="",category="Other",amount="",notes=""};
        if (structKeyExists(url,"id") && isSimpleValue(url.id) && len(url.id)) {
            rc.entry=application.ledger.get(rc.user.id,url.id);
            rc.entry.amount=numberFormat(rc.entry.amountCents/100,"0.00");
            rc.title="Edit transaction";
        } else if (structKeyExists(url,"type") && isSimpleValue(url.type) && url.type=="income") rc.entry.type="income";
    }
    function save(rc) {
        // Only form fields may influence mutations; URL fields never supply record data.
        var fields={};
        for (var key in ["id","type","date","description","category","amount","notes"]) fields[key]=structKeyExists(form,key) && isSimpleValue(form[key]) ? form[key] : "";
        try {
            application.ledger.save(rc.user.id,fields);
            session.notice="Transaction saved.";
            variables.fw.redirect("transactions.default");
        } catch (Tracker.Validation e) {
            rc.error=e.message; rc.title="Review transaction"; rc.entry=fields;
            rc.categories=application.ledger.categories();
            variables.fw.setView("transactions.edit");
        }
    }
    function delete(rc) {
        application.ledger.remove(rc.user.id,structKeyExists(form,"id") && isSimpleValue(form.id) ? form.id : "");
        session.notice="Transaction deleted.";
        variables.fw.redirect("transactions.default");
    }
    function export(rc) {
        default(rc);
        var lines=['"Date","Type","Description","Category","Amount excluding GST","GST","Total","Notes"'];
        for (var item in rc.records) {
            var cells=[item.date,item.type,item.description,item.category,numberFormat(item.amountCents/100,"0.00"),numberFormat(item.gstCents/100,"0.00"),numberFormat((item.amountCents+item.gstCents)/100,"0.00"),item.notes];
            var escaped=[];
            for (var cell in cells) {
                // Spreadsheet formula injection: guard leading operators and control characters.
                if (reFind("^[\s]*[=+@-]",cell) || reFind("^[\t\r\n]",cell)) cell="'" & cell;
                arrayAppend(escaped,'"' & replace(cell,'"','""',"all") & '"');
            }
            arrayAppend(lines,arrayToList(escaped,","));
        }
        cfheader(name="Content-Disposition",value='attachment; filename="ledger-transactions.csv"');
        variables.fw.renderData("text",arrayToList(lines,chr(13)&chr(10))).type(function(payload) { return {contentType="text/csv; charset=utf-8",output=payload.data}; });
    }
}
