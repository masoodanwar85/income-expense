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
            description=row.description,categoryId=row.category_id,category=row.category,amountCents=row.amount_cents,
            gstCents=row.gst_cents,claimableGstCents=row.claimable_gst_cents,claimableBasisPoints=row.gst_claimable_bps,gstReviewed=row.gst_reviewed==1,notes=row.notes};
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
        var duplicate=run("SELECT id FROM bas_users WHERE email=:email",{email=textParam(emailAddress)});
        if (duplicate.recordCount) invalid("An account with this email already exists. Please sign in.");
        try {
            transaction {
            run("INSERT INTO bas_users (id,display_name,email,password_hash,password_salt,password_algorithm,password_iterations) VALUES (:id,:name,:email,:digest,:salt,:algorithm,:iterations)",
                {id=textParam(user.id),name=textParam(user.name),email=textParam(user.email),
                 digest=textParam(digest),salt=textParam(salt),algorithm=textParam("PBKDF2WithHmacSHA256"),
                 iterations={value=600000,cfsqltype="cf_sql_integer"}});

            }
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
    private void function lockCategoryOwner(required string owner) {
        // All category changes and transaction saves share this catalog lock.
        run("SELECT id FROM bas_users WHERE role='super_admin' FOR UPDATE");
    }
    public array function categoryOptions(required string owner) {
        var rows=run("SELECT id,name FROM bas_categories ORDER BY name");
        var options=[];
        for(var row in rows) arrayAppend(options,{id=row.id,name=row.name});
        return options;
    }
    public array function categories(required string owner) {
        var rows=run("SELECT name FROM bas_categories ORDER BY name");
        var names=[];
        for(var row in rows) arrayAppend(names,row.name);
        return names;
    }
    public array function listCategories(required string owner) {
        requireAdmin(arguments.owner);
        var rows=run("SELECT c.id,c.name,((SELECT COUNT(*) FROM bas_transactions t WHERE t.category_id=c.id)+(SELECT COUNT(*) FROM bas_super_movements m WHERE m.category_id=c.id)) AS usage_count FROM bas_categories c ORDER BY c.name");
        var result=[];
        for(var row in rows) arrayAppend(result,{id=row.id,name=row.name,usageCount=row.usage_count});
        return result;
    }
    public struct function getCategory(required string owner,required string id) {
        requireAdmin(arguments.owner);
        var rows=run("SELECT c.id,c.name,((SELECT COUNT(*) FROM bas_transactions t WHERE t.category_id=c.id)+(SELECT COUNT(*) FROM bas_super_movements m WHERE m.category_id=c.id)) AS usage_count FROM bas_categories c WHERE c.id=:id",{id=textParam(arguments.id)});
        for(var row in rows) return {id=row.id,name=row.name,usageCount=row.usage_count};
        throw(type="Tracker.NotFound",message="Category not found.");
    }
    public struct function saveCategory(required string owner,required string name,string id="") {
        requireAdmin(arguments.owner);
        var categoryName=trim(arguments.name);
        if(!len(categoryName) || len(categoryName)>40 || reFind("[\x00-\x1F\x7F]",categoryName)) invalid("Enter a category name between 1 and 40 characters, without control characters.");
        var category={id=len(arguments.id)?arguments.id:createUUID(),name=categoryName};
        var found=true;var duplicate=false;
        transaction {
            lockCategoryOwner(arguments.owner);
            if(len(arguments.id)) {
                var current=run("SELECT name FROM bas_categories WHERE id=:id",{id=textParam(arguments.id)});
                found=current.recordCount>0;
            }
            if(found) {
                var existing=run("SELECT id FROM bas_categories WHERE name=:name AND id<>:id",{name=textParam(categoryName),id=textParam(category.id)});
                duplicate=existing.recordCount>0;
                if(!duplicate) {
                    if(len(arguments.id)) {
                        run("UPDATE bas_categories SET name=:name WHERE id=:id",{name=textParam(categoryName),id=textParam(category.id)});
                    } else run("INSERT INTO bas_categories (id,name) VALUES (:id,:name)",{id=textParam(category.id),name=textParam(categoryName)});
                }
            }
        }
        if(!found) throw(type="Tracker.NotFound",message="Category not found.");
        if(duplicate) invalid("A category with that name already exists.");
        return category;
    }
    public void function removeCategory(required string owner,required string id) {
        requireAdmin(arguments.owner);
        var found=false;var used=false;
        transaction {
            lockCategoryOwner(arguments.owner);
            var category=run("SELECT name FROM bas_categories WHERE id=:id",{id=textParam(arguments.id)});
            found=category.recordCount>0;
            if(found) {
                var usage=run("SELECT id FROM bas_transactions WHERE category_id=:id UNION ALL SELECT id FROM bas_super_movements WHERE category_id=:id LIMIT 1",{id=textParam(arguments.id)});
                used=usage.recordCount>0;
                if(!used) run("DELETE FROM bas_categories WHERE id=:id",{id=textParam(arguments.id)});
            }
        }
        if(!found) throw(type="Tracker.NotFound",message="Category not found.");
        if(used) invalid("This category is used by transactions. Reassign those transactions before deleting it.");
    }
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
        for (var key in ["id","type","date","description","categoryId","amount","notes","expenseGst","claimablePercent"]) {
            if (!structKeyExists(f,key)) f[key]="";
            if (!isSimpleValue(f[key])) invalid("Invalid transaction fields.");
        }
        if (!listFind("income,expense",f.type)) invalid("Choose income or expense.");
        if (!reFind("^\d{4}-\d{2}-\d{2}$",f.date) || !isDate(f.date) || dateFormat(parseDateTime(f.date),"yyyy-mm-dd")!=f.date || left(f.date,4)<1900 || left(f.date,4)>2100) invalid("Enter a valid date between 1900 and 2100.");
        if (!len(trim(f.description)) || len(trim(f.description))>120) invalid("Enter a description (up to 120 characters).");
        if (!len(f.categoryId) || len(f.categoryId)>36) invalid("Choose a category from the shared list.");
        if (len(f.notes)>1000) invalid("Keep notes to 1,000 characters or fewer.");
        var amountCents=cents(trim(f.amount));
        var expenseGst=0;var credit=0;var basisPoints=0;
        var reviewed=f.type=="income" || len(trim(f.expenseGst))>0;
        if(f.type=="expense" && reviewed) {
            var gstValue=trim(f.expenseGst);
            if(!reFind("^[0-9]{1,9}(\.[0-9]{1,2})?$",gstValue)) invalid("Enter a non-negative expense GST amount with up to two decimal places.");
            expenseGst=val(gstValue)==0?0:cents(gstValue);
            if(expenseGst>amountCents) invalid("Expense GST cannot exceed the amount excluding GST.");
            var percentage=len(trim(f.claimablePercent))?trim(f.claimablePercent):"0";
            if(!reFind("^[0-9]{1,3}(\.[0-9]{1,2})?$",percentage) || val(percentage)>100) invalid("Enter a claimable percentage between 0 and 100, with up to two decimal places.");
            var percentageParts=listToArray(percentage,".");
            basisPoints=val(percentageParts[1])*100+(arrayLen(percentageParts)>1?val(left(percentageParts[2]&"0",2)):0);
            credit=fix((expenseGst*basisPoints+5000)/10000);
        }
        var item={id=len(f.id)?f.id:createUUID(),userId=arguments.owner,type=f.type,date=f.date,description=trim(f.description),categoryId=f.categoryId,category="",amountCents=amountCents,gstCents=f.type=="income"?gst(amountCents):expenseGst,claimableGstCents=credit,claimableBasisPoints=basisPoints,gstReviewed=reviewed,notes=trim(f.notes)};
        var params={id=textParam(item.id),owner=textParam(arguments.owner),type=textParam(item.type),
            date={value=item.date,cfsqltype="cf_sql_date"},description=textParam(item.description),
            categoryId=textParam(item.categoryId),amount={value=item.amountCents,cfsqltype="cf_sql_bigint"},
            gst={value=item.gstCents,cfsqltype="cf_sql_bigint"},credit={value=item.claimableGstCents,cfsqltype="cf_sql_bigint"},bps={value=item.claimableBasisPoints,cfsqltype="cf_sql_integer"},reviewed={value=item.gstReviewed?1:0,cfsqltype="cf_sql_integer"},notes=textParam(item.notes)};
        var found=true;
        transaction {
            lockCategoryOwner(arguments.owner);
            var chosen=run("SELECT id,name FROM bas_categories WHERE id=:categoryId",{categoryId=textParam(f.categoryId)});
            if(chosen.recordCount) {
                item.category=chosen.name[1];
                item.categoryId=chosen.id[1];
                params.categoryId=textParam(item.categoryId);
                if (len(f.id)) {
                    var owned=run("SELECT id FROM bas_transactions WHERE id=:id AND user_id=:owner FOR UPDATE",{id=params.id,owner=params.owner});
                    found=owned.recordCount>0;
                    if (found) run("UPDATE bas_transactions SET transaction_type=:type,transaction_date=:date,description=:description,category_id=:categoryId,amount_cents=:amount,gst_cents=:gst,claimable_gst_cents=:credit,gst_claimable_bps=:bps,gst_reviewed=:reviewed,notes=:notes WHERE id=:id AND user_id=:owner",params);
                } else {
                    run("INSERT INTO bas_transactions (id,user_id,transaction_type,transaction_date,description,category_id,amount_cents,gst_cents,claimable_gst_cents,gst_claimable_bps,gst_reviewed,notes) VALUES (:id,:owner,:type,:date,:description,:categoryId,:amount,:gst,:credit,:bps,:reviewed,:notes)",params);
                }
            }
        }
        if(!chosen.recordCount) invalid("Choose a category from the shared list.");
        if(!found) throw(type="Tracker.NotFound",message="Transaction not found.");
        return item;
    }
    public array function records(required string owner, string month="", string type="", string search="",any startDate="",any endDate="") {
        var sql="SELECT t.id,t.user_id,t.transaction_type,DATE_FORMAT(t.transaction_date,'%Y-%m-%d') AS entry_date,t.description,t.category_id,c.name AS category,t.amount_cents,t.gst_cents,t.claimable_gst_cents,t.gst_claimable_bps,t.gst_reviewed,t.notes FROM bas_transactions t INNER JOIN bas_categories c ON c.id=t.category_id WHERE t.user_id=:owner";
        var params={owner=textParam(arguments.owner)};
        if(isDate(arguments.startDate) && isDate(arguments.endDate)) {
            sql &= " AND t.transaction_date>=:rangeStart AND t.transaction_date<:rangeEnd";
            params.rangeStart={value=arguments.startDate,cfsqltype="cf_sql_date"};
            params.rangeEnd={value=arguments.endDate,cfsqltype="cf_sql_date"};
        } else if (len(arguments.month)) {
            if (!reFind("^[0-9]{4}-(0[1-9]|1[0-2])$",arguments.month) || left(arguments.month,4)<1900 || left(arguments.month,4)>2100) invalid("Choose a valid month between 1900 and 2100.");
            var monthStart=createDate(val(left(arguments.month,4)),val(right(arguments.month,2)),1);
            sql &= " AND t.transaction_date>=:startDate AND t.transaction_date<:endDate";
            params.startDate={value=monthStart,cfsqltype="cf_sql_date"};
            params.endDate={value=dateAdd("m",1,monthStart),cfsqltype="cf_sql_date"};
        }
        if (len(arguments.type)) {
            sql &= " AND t.transaction_type=:type";
            params.type=textParam(arguments.type);
        }
        if (len(arguments.search)) {
            // LOCATE searches literal text, without interpreting SQL LIKE wildcards.
            sql &= " AND LOCATE(:search,CONCAT(t.description,' ',c.name,' ',t.notes))>0";
            params.search=textParam(arguments.search);
        }
        sql &= " ORDER BY t.transaction_date DESC,t.created_at DESC,t.id DESC";
        var rows=run(sql,params);
        var result=[];
        for (var row in rows) arrayAppend(result,entryFromRow(row));
        return result;
    }
    public struct function get(required string owner, required string id) {
        var rows=run("SELECT t.id,t.user_id,t.transaction_type,DATE_FORMAT(t.transaction_date,'%Y-%m-%d') AS entry_date,t.description,t.category_id,c.name AS category,t.amount_cents,t.gst_cents,t.claimable_gst_cents,t.gst_claimable_bps,t.gst_reviewed,t.notes FROM bas_transactions t INNER JOIN bas_categories c ON c.id=t.category_id WHERE t.user_id=:owner AND t.id=:id",{owner=textParam(arguments.owner),id=textParam(arguments.id)});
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
        var total={income=0,expenses=0,gst=0,balance=0,receipts=0,gstPaid=0,claimableGst=0,netGst=0,pendingGst=0};
        for (var item in arguments.records) {
            if (item.type=="income") { total.income+=item.amountCents; total.gst+=item.gstCents; }
            else {
                total.expenses+=item.amountCents;
                total.gstPaid+=item.gstCents;
                total.claimableGst+=item.claimableGstCents;
                if(!item.gstReviewed) total.pendingGst++;
            }
        }
        total.netGst=total.gst-total.claimableGst;
        total.balance=total.income-total.expenses;
        total.receipts=total.income+total.gst;
        return total;
    }
}
