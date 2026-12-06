component {
    public any function init(string datasource="basDSN") { variables.datasource=arguments.datasource;return this; }
    private any function run(required string sql,struct params={}) {return queryExecute(arguments.sql,arguments.params,{datasource=variables.datasource});}
    private struct function text(required string value) {return {value=arguments.value,cfsqltype="cf_sql_varchar"};}
    private void function invalid(required string message) {throw(type="Tracker.Validation",message=arguments.message);}
    private void function validDate(required string value) {
        if(!reFind("^\d{4}-\d{2}-\d{2}$",arguments.value) || !isDate(arguments.value) || dateFormat(parseDateTime(arguments.value),"yyyy-mm-dd")!=arguments.value || left(arguments.value,4)<1900 || left(arguments.value,4)>2100) invalid("Enter a valid date between 1900 and 2100.");
    }
    private numeric function cents(required string value,boolean positive=false) {
        if(!reFind("^[0-9]{1,9}(\.[0-9]{1,2})?$",arguments.value)) invalid("Enter manual amounts with up to two decimal places (maximum 999,999,999.99).");
        var parts=listToArray(arguments.value,".");var result=val(parts[1])*100+(arrayLen(parts)>1?val(left(parts[2]&"0",2)):0);
        if(arguments.positive && result<=0) invalid("Gross pay must be greater than zero.");return result;
    }
    private string function selection() {return "SELECT id,user_id,employer,DATE_FORMAT(pay_date,'%Y-%m-%d') AS entry_date,COALESCE(DATE_FORMAT(period_start,'%Y-%m-%d'),'') AS period_start_text,COALESCE(DATE_FORMAT(period_end,'%Y-%m-%d'),'') AS period_end_text,gross_cents,tax_cents,deductions_cents,employer_super_cents,notes FROM bas_primary_income";}
    private struct function entry(required struct row) {
        return {id=row.id,userId=row.user_id,employer=row.employer,date=row.entry_date,periodStart=row.period_start_text,periodEnd=row.period_end_text,grossCents=row.gross_cents,taxCents=row.tax_cents,deductionsCents=row.deductions_cents,employerSuperCents=row.employer_super_cents,netCents=row.gross_cents-row.tax_cents-row.deductions_cents,notes=row.notes};
    }
    public array function records(required string owner,any startDate="",any endDate="") {
        var sql=selection()&" WHERE user_id=:owner";var params={owner=text(arguments.owner)};
        if(isDate(arguments.startDate) && isDate(arguments.endDate)) {sql&=" AND pay_date>=:startDate AND pay_date<:endDate";params.startDate={value=arguments.startDate,cfsqltype="cf_sql_date"};params.endDate={value=arguments.endDate,cfsqltype="cf_sql_date"};}
        var rows=run(sql&" ORDER BY pay_date DESC,created_at DESC,id DESC",params);var result=[];
        for(var row in rows) arrayAppend(result,entry(row));return result;
    }
    public struct function get(required string owner,required string id) {
        var rows=run(selection()&" WHERE user_id=:owner AND id=:id",{owner=text(arguments.owner),id=text(arguments.id)});
        for(var row in rows)return entry(row);throw(type="Tracker.NotFound",message="Payslip not found.");
    }
    public struct function save(required string owner,required struct fields) {
        var f=duplicate(arguments.fields);
        for(var key in ["id","employer","date","periodStart","periodEnd","gross","tax","deductions","employerSuper","notes"]){if(!structKeyExists(f,key))f[key]="";if(!isSimpleValue(f[key]))invalid("Invalid payslip fields.");}
        f.employer=trim(f.employer);if(!len(f.employer)||len(f.employer)>120)invalid("Enter an employer or source (up to 120 characters).");
        validDate(f.date);if(len(f.periodStart)!=0 || len(f.periodEnd)!=0){if(!len(f.periodStart)||!len(f.periodEnd))invalid("Enter both pay period dates, or leave both empty.");validDate(f.periodStart);validDate(f.periodEnd);if(dateCompare(parseDateTime(f.periodStart),parseDateTime(f.periodEnd))>0)invalid("Pay period end must be on or after its start.");}
        if(len(f.notes)>1000)invalid("Keep notes to 1,000 characters or fewer.");
        var gross=cents(trim(f.gross),true);var tax=cents(len(trim(f.tax))?trim(f.tax):"0");var deductions=cents(len(trim(f.deductions))?trim(f.deductions):"0");var employerSuper=cents(len(trim(f.employerSuper))?trim(f.employerSuper):"0");
        if(tax+deductions>gross)invalid("Tax withheld and deductions cannot exceed gross pay.");
        var id=len(f.id)?f.id:createUUID();var params={id=text(id),owner=text(arguments.owner),employer=text(f.employer),payDate={value=f.date,cfsqltype="cf_sql_date"},periodStart={value=f.periodStart,cfsqltype="cf_sql_date",null=!len(f.periodStart)},periodEnd={value=f.periodEnd,cfsqltype="cf_sql_date",null=!len(f.periodEnd)},gross={value=gross,cfsqltype="cf_sql_bigint"},tax={value=tax,cfsqltype="cf_sql_bigint"},deductions={value=deductions,cfsqltype="cf_sql_bigint"},employerSuper={value=employerSuper,cfsqltype="cf_sql_bigint"},notes=text(trim(f.notes))};
        var found=true;
        transaction {
            if(len(f.id)){var owned=run("SELECT id FROM bas_primary_income WHERE id=:id AND user_id=:owner FOR UPDATE",{id=params.id,owner=params.owner});found=owned.recordCount>0;if(found)run("UPDATE bas_primary_income SET employer=:employer,pay_date=:payDate,period_start=:periodStart,period_end=:periodEnd,gross_cents=:gross,tax_cents=:tax,deductions_cents=:deductions,employer_super_cents=:employerSuper,notes=:notes WHERE id=:id AND user_id=:owner",params);}
            else run("INSERT INTO bas_primary_income(id,user_id,employer,pay_date,period_start,period_end,gross_cents,tax_cents,deductions_cents,employer_super_cents,notes) VALUES(:id,:owner,:employer,:payDate,:periodStart,:periodEnd,:gross,:tax,:deductions,:employerSuper,:notes)",params);
        }
        if(!found)throw(type="Tracker.NotFound",message="Payslip not found.");return get(arguments.owner,id);
    }
    public void function remove(required string owner,required string id) {
        var params={owner=text(arguments.owner),id=text(arguments.id)};var found=false;
        transaction {var owned=run("SELECT id FROM bas_primary_income WHERE id=:id AND user_id=:owner FOR UPDATE",params);found=owned.recordCount>0;if(found)run("DELETE FROM bas_primary_income WHERE id=:id AND user_id=:owner",params);}
        if(!found)throw(type="Tracker.NotFound",message="Payslip not found.");
    }
    public struct function totals(required array records) {
        var result={gross=0,tax=0,deductions=0,net=0,employerSuper=0,pendingGst=0};
        for(var row in arguments.records){result.gross+=row.grossCents;result.tax+=row.taxCents;result.deductions+=row.deductionsCents;result.net+=row.netCents;result.employerSuper+=row.employerSuperCents;}return result;
    }
}
