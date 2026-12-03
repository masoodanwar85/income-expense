component {
    public any function init(string datasource="basDSN") {
        variables.datasource=arguments.datasource;
        return this;
    }
    private any function run(required string sql, struct params={}) {
        return queryExecute(arguments.sql,arguments.params,{datasource=variables.datasource});
    }
    private struct function textParam(required string value) {
        return {value=arguments.value,cfsqltype="cf_sql_varchar"};
    }
    private struct function entryFromRow(required struct row) {
        return {id=row.id,userId=row.user_id,type=row.transaction_type,date=row.entry_date,
            description=row.description,category=row.category,amountCents=row.amount_cents,
            gstCents=row.gst_cents,notes=row.notes};
    }
    private void function invalid(required string message) { throw(type="Tracker.Validation",message=arguments.message); }
    private struct function insertUser(required string name, required string email, required string password, required string confirm) {
        var displayName = trim(arguments.name);
        var emailAddress = lcase(trim(arguments.email));
        if (!len(displayName) || len(displayName)>60) invalid("Enter your name (up to 60 characters).");
        if (len(emailAddress)>254 || !isValid("email",emailAddress)) invalid("Enter a valid email address.");
        if (len(arguments.password)<12 || len(arguments.password)>128) invalid("Use a password between 12 and 128 characters.");
        if (compare(arguments.password,arguments.confirm)!=0) invalid("Your passwords do not match.");
        var salt = toBase64(generateSecretKey("AES",256));
        var digest = generatePBKDFKey("PBKDF2WithHmacSHA256",arguments.password,salt,600000,256);
        var user = {id=createUUID(), name=displayName, email=emailAddress, salt=salt, passwordHash=digest};
        try {
            run("INSERT INTO bas_users (id,display_name,email,password_hash,password_salt,password_algorithm,password_iterations) VALUES (:id,:name,:email,:digest,:salt,:algorithm,:iterations)",
                {id=textParam(user.id),name=textParam(user.name),email=textParam(user.email),
                 digest=textParam(digest),salt=textParam(salt),algorithm=textParam("PBKDF2WithHmacSHA256"),
                 iterations={value=600000,cfsqltype="cf_sql_integer"}});
        } catch (database error) {
            // The unique email index also handles simultaneous registrations.
            var existing=run("SELECT id FROM bas_users WHERE email=:email",{email=textParam(emailAddress)});
            if (existing.recordCount) invalid("An account with this email already exists. Please sign in.");
            rethrow;
        }
        return {id=user.id,name=user.name,email=user.email};
    }
    public struct function currentUser(required string id) {
        var rows=run("SELECT id,display_name,email,role,auth_version FROM bas_users WHERE id=:id",{id=textParam(arguments.id)});
        if (!rows.recordCount) return {};
        return {id=rows.id[1],name=rows.display_name[1],email=rows.email[1],role=rows.role[1],authVersion=rows.auth_version[1]};
    }
    private void function requireAdmin(required string actor) {
        var user=currentUser(arguments.actor);
        if (!structKeyExists(user,"role") || user.role!="super_admin") throw(type="Tracker.Forbidden",message="Only the Super Admin can manage users.");
    }
    public struct function createUser(required string actor, required string name, required string email, required string password, required string confirm) {
        requireAdmin(arguments.actor);
        return insertUser(arguments.name,arguments.email,arguments.password,arguments.confirm);
    }
    public array function listUsers(required string actor) {
        requireAdmin(arguments.actor);
        var rows=run("SELECT id,display_name,email,role,created_at FROM bas_users ORDER BY created_at DESC,id DESC");
        var result=[];
        for (var row in rows) arrayAppend(result,{id=row.id,name=row.display_name,email=row.email,role=row.role,createdAt=row.created_at});
        return result;
    }
    public struct function changePassword(required string owner, required string currentPassword, required string password, required string confirm) {
        if (len(arguments.currentPassword)>128) invalid("Current password is incorrect.");
        if (len(arguments.password)<12 || len(arguments.password)>128) invalid("Use a password between 12 and 128 characters.");
        if (compare(arguments.password,arguments.confirm)!=0) invalid("Your passwords do not match.");
        if (compare(arguments.password,arguments.currentPassword)==0) invalid("Choose a new password different from your current password.");
        var account=run("SELECT email,password_hash,auth_version FROM bas_users WHERE id=:id",{id=textParam(arguments.owner)});
        if (!account.recordCount) invalid("Current password is incorrect.");
        try { authenticate(account.email[1],arguments.currentPassword); }
        catch (Tracker.Validation error) { invalid("Current password is incorrect."); }
        var salt=toBase64(generateSecretKey("AES",256));
        var digest=generatePBKDFKey("PBKDF2WithHmacSHA256",arguments.password,salt,600000,256);
        var changed=false;
        transaction {
            var locked=run("SELECT password_hash,auth_version FROM bas_users WHERE id=:id FOR UPDATE",{id=textParam(arguments.owner)});
            if (locked.recordCount && compare(locked.password_hash[1],account.password_hash[1])==0 && locked.auth_version[1]==account.auth_version[1]) {
                run("UPDATE bas_users SET password_hash=:digest,password_salt=:salt,password_algorithm='PBKDF2WithHmacSHA256',password_iterations=600000,auth_version=auth_version+1 WHERE id=:id",{digest=textParam(digest),salt=textParam(salt),id=textParam(arguments.owner)});
                changed=true;
            }
        }
        if (!changed) invalid("Your account changed. Sign in again before changing your password.");
        return currentUser(arguments.owner);
    }
    public struct function authenticate(required string email, required string password) {
        var account=run("SELECT id,display_name,email,role,auth_version,password_hash,password_salt,password_algorithm,password_iterations FROM bas_users WHERE email=:email",{email=textParam(lcase(trim(arguments.email)))});
        // Derive a key even for unknown accounts to avoid a cheap email timing oracle.
        var salt=account.recordCount ? account.password_salt[1] : "LedgerDummySaltNotAnAccount";
        var algorithm=account.recordCount ? account.password_algorithm[1] : "PBKDF2WithHmacSHA256";
        var iterations=account.recordCount ? account.password_iterations[1] : 600000;
        var digest=generatePBKDFKey(algorithm,arguments.password,salt,iterations,256);
        if (!account.recordCount) invalid("Email or password is incorrect.");
        if (!createObject("java","java.security.MessageDigest").isEqual(charsetDecode(digest,"utf-8"),charsetDecode(account.password_hash[1],"utf-8"))) invalid("Email or password is incorrect.");
        return {id=account.id[1],name=account.display_name[1],email=account.email[1],role=account.role[1],authVersion=account.auth_version[1]};
    }
    public array function categories() { return ["Salary","Freelance","Business","Investments","Food & dining","Transport","Shopping","Housing","Utilities","Health","Entertainment","Other"]; }
    public numeric function cents(required string amount) {
        if (!reFind("^[0-9]{1,9}(\.[0-9]{1,2})?$",arguments.amount)) invalid("Enter a positive amount with up to two decimal places (maximum 999,999,999.99).");
        var parts=listToArray(arguments.amount,".");
        var value=val(parts[1])*100 + (arrayLen(parts)>1 ? val(left(parts[2]&"0",2)) : 0);
        if (value<=0) invalid("Enter a positive amount greater than zero.");
        return value;
    }
    public numeric function gst(required numeric cents) { return fix((arguments.cents+5)/10); }
    public string function money(required numeric cents) { return numberFormat(arguments.cents/100,",0.00"); }
    public struct function save(required string owner, required struct fields) {
        var f=arguments.fields;
        for (var key in ["id","type","date","description","category","amount","notes"]) {
            if (!structKeyExists(f,key)) f[key]="";
            if (!isSimpleValue(f[key])) invalid("Invalid transaction fields.");
        }
        if (!listFind("income,expense",f.type)) invalid("Choose income or expense.");
        if (!reFind("^\d{4}-\d{2}-\d{2}$",f.date) || !isDate(f.date) || dateFormat(parseDateTime(f.date),"yyyy-mm-dd")!=f.date || left(f.date,4)<1900 || left(f.date,4)>2100) invalid("Enter a valid date between 1900 and 2100.");
        if (!len(trim(f.description)) || len(trim(f.description))>120) invalid("Enter a description (up to 120 characters).");
        if (!arrayFind(categories(),f.category)) invalid("Choose a category from the list.");
        if (len(f.notes)>1000) invalid("Keep notes to 1,000 characters or fewer.");
        var amountCents=cents(trim(f.amount));
        var item={id=len(f.id)?f.id:createUUID(),userId=arguments.owner,type=f.type,date=f.date,description=trim(f.description),category=f.category,amountCents=amountCents,gstCents=f.type=="income"?gst(amountCents):0,notes=trim(f.notes)};
        var params={id=textParam(item.id),owner=textParam(arguments.owner),type=textParam(item.type),
            date={value=item.date,cfsqltype="cf_sql_date"},description=textParam(item.description),
            category=textParam(item.category),amount={value=item.amountCents,cfsqltype="cf_sql_bigint"},
            gst={value=item.gstCents,cfsqltype="cf_sql_bigint"},notes=textParam(item.notes)};
        if (len(f.id)) {
            transaction {
                // Lock/check ownership first. An unchanged update can report zero affected rows.
                var owned=run("SELECT id FROM bas_transactions WHERE id=:id AND user_id=:owner FOR UPDATE",{id=params.id,owner=params.owner});
                if (owned.recordCount) run("UPDATE bas_transactions SET transaction_type=:type,transaction_date=:date,description=:description,category=:category,amount_cents=:amount,gst_cents=:gst,notes=:notes WHERE id=:id AND user_id=:owner",params);
            }
            if (!owned.recordCount) throw(type="Tracker.NotFound",message="Transaction not found.");
        } else {
            run("INSERT INTO bas_transactions (id,user_id,transaction_type,transaction_date,description,category,amount_cents,gst_cents,notes) VALUES (:id,:owner,:type,:date,:description,:category,:amount,:gst,:notes)",params);
        }
        return item;
    }
    public array function records(required string owner, string month="", string type="", string search="") {
        var sql="SELECT id,user_id,transaction_type,DATE_FORMAT(transaction_date,'%Y-%m-%d') AS entry_date,description,category,amount_cents,gst_cents,notes FROM bas_transactions WHERE user_id=:owner";
        var params={owner=textParam(arguments.owner)};
        if (len(arguments.month)) {
            if (!reFind("^[0-9]{4}-(0[1-9]|1[0-2])$",arguments.month) || left(arguments.month,4)<1900 || left(arguments.month,4)>2100) invalid("Choose a valid month between 1900 and 2100.");
            var startDate=createDate(val(left(arguments.month,4)),val(right(arguments.month,2)),1);
            sql &= " AND transaction_date>=:startDate AND transaction_date<:endDate";
            params.startDate={value=startDate,cfsqltype="cf_sql_date"};
            params.endDate={value=dateAdd("m",1,startDate),cfsqltype="cf_sql_date"};
        }
        if (len(arguments.type)) {
            sql &= " AND transaction_type=:type";
            params.type=textParam(arguments.type);
        }
        if (len(arguments.search)) {
            // LOCATE searches literal text, without interpreting SQL LIKE wildcards.
            sql &= " AND LOCATE(:search,CONCAT(description,' ',category,' ',notes))>0";
            params.search=textParam(arguments.search);
        }
        sql &= " ORDER BY transaction_date DESC,created_at DESC,id DESC";
        var rows=run(sql,params);
        var result=[];
        for (var row in rows) arrayAppend(result,entryFromRow(row));
        return result;
    }
    public struct function get(required string owner, required string id) {
        var rows=run("SELECT id,user_id,transaction_type,DATE_FORMAT(transaction_date,'%Y-%m-%d') AS entry_date,description,category,amount_cents,gst_cents,notes FROM bas_transactions WHERE user_id=:owner AND id=:id",{owner=textParam(arguments.owner),id=textParam(arguments.id)});
        for (var row in rows) return entryFromRow(row);
        throw(type="Tracker.NotFound",message="Transaction not found.");
    }
    public void function remove(required string owner, required string id) {
        var params={owner=textParam(arguments.owner),id=textParam(arguments.id)};
        transaction {
            var owned=run("SELECT id FROM bas_transactions WHERE user_id=:owner AND id=:id FOR UPDATE",params);
            if (owned.recordCount) run("DELETE FROM bas_transactions WHERE user_id=:owner AND id=:id",params);
        }
        if (!owned.recordCount) throw(type="Tracker.NotFound",message="Transaction not found.");
    }
    public struct function totals(required array records) {
        var total={income=0,expenses=0,gst=0,balance=0,receipts=0};
        for (var item in arguments.records) {
            if (item.type=="income") { total.income+=item.amountCents; total.gst+=item.gstCents; }
            else total.expenses+=item.amountCents;
        }
        total.balance=total.income-total.expenses;
        total.receipts=total.income+total.gst;
        return total;
    }
}
