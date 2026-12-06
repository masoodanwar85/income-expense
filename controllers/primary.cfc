component {
    function init(fw){variables.fw=fw;return this;}
    function default(rc){rc.title="Primary Income";rc.period=application.periods.resolve(url);rc.records=application.primary.records(rc.user.id,rc.period.startDate,rc.period.endDate);rc.totals=application.primary.totals(rc.records);}
    function edit(rc){
        rc.title="New payslip";rc.entry={id="",employer="",date=dateFormat(now(),"yyyy-mm-dd"),periodStart="",periodEnd="",gross="",tax="0.00",deductions="0.00",employerSuper="0.00",notes=""};
        if(structKeyExists(url,"id")&&isSimpleValue(url.id)&&len(url.id)){rc.entry=application.primary.get(rc.user.id,url.id);for(var key in ["gross","tax","deductions","employerSuper"])rc.entry[key]=numberFormat(rc.entry[key&"Cents"]/100,"0.00");rc.title="Edit payslip";}
    }
    function save(rc){var fields={};for(var key in ["id","employer","date","periodStart","periodEnd","gross","tax","deductions","employerSuper","notes"])fields[key]=structKeyExists(form,key)&&isSimpleValue(form[key])?form[key]:"";
        try{application.primary.save(rc.user.id,fields);session.notice="Payslip saved.";variables.fw.redirect("primary.default");}catch(Tracker.Validation e){rc.error=e.message;rc.entry=fields;rc.title="Review payslip";variables.fw.setView("primary.edit");}
    }
    function delete(rc){application.primary.remove(rc.user.id,structKeyExists(form,"id")&&isSimpleValue(form.id)?form.id:"");session.notice="Payslip deleted.";variables.fw.redirect("primary.default");}
    function export(rc){default(rc);var lines=['"Pay date","Employer or source","Period start","Period end","Gross pay","Tax withheld","Deductions","Net pay","Employer super","Notes"'];
        for(var item in rc.records){var cells=[item.date,item.employer,item.periodStart,item.periodEnd,numberFormat(item.grossCents/100,"0.00"),numberFormat(item.taxCents/100,"0.00"),numberFormat(item.deductionsCents/100,"0.00"),numberFormat(item.netCents/100,"0.00"),numberFormat(item.employerSuperCents/100,"0.00"),item.notes];var escaped=[];for(var cell in cells){if(reFind("^[\s]*[=+@-]",cell)||reFind("^[\t\r\n]",cell))cell="'"&cell;arrayAppend(escaped,'"'&replace(cell,'"','""',"all")&'"');}arrayAppend(lines,arrayToList(escaped,","));}
        cfheader(name="Content-Disposition",value='attachment; filename="primary-income.csv"');variables.fw.renderData("text",arrayToList(lines,chr(13)&chr(10))).type(function(payload){return {contentType="text/csv; charset=utf-8",output=payload.data};});
    }
}
