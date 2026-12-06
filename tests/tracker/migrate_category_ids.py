"""Apply migration 006 through basDSN with explicit mapping guards and row checks."""
from cf_support import execute

if __name__=='__main__':
    print(execute('''
    o={datasource="basDSN"};
    before=queryExecute("SELECT COUNT(*) AS n,COALESCE(SUM(amount_cents),0) AS amount,COALESCE(SUM(gst_cents),0) AS gst FROM bas_transactions",{},o);
    oldColumn=queryExecute("SHOW COLUMNS FROM bas_transactions LIKE 'category'",{},o);
    if(oldColumn.recordCount){
        missing=queryExecute("SELECT COUNT(*) AS n FROM bas_transactions t LEFT JOIN bas_categories c ON c.name=t.category WHERE c.id IS NULL",{},o);
        if(missing.n[1]>0)throw(type="Migration.Unmapped",message="Migration stopped: transaction category names are unmapped.");
        script=fileRead(expandPath("/ledgerapp/database/migrations/006_category_ids.sql"));
        phases=listToArray(script,"-- FINALIZE",true,true);
        newColumn=queryExecute("SHOW COLUMNS FROM bas_transactions LIKE 'category_id'",{},o);
        for(statement in listToArray(phases[1],";")){
            if(!len(trim(statement)))continue;
            if(newColumn.recordCount && findNoCase("ADD COLUMN category_id",statement))continue;
            queryExecute(statement,{},o);
        }
        missing=queryExecute("SELECT COUNT(*) AS n FROM bas_transactions t LEFT JOIN bas_categories c ON c.id=t.category_id WHERE c.id IS NULL OR c.name<>t.category",{},o);
        if(missing.n[1]>0)throw(type="Migration.Unmapped",message="Migration stopped: backfilled category IDs do not match.");
        for(statement in listToArray(phases[2],";"))if(len(trim(statement)))queryExecute(statement,{},o);
    }
    after=queryExecute("SELECT COUNT(*) AS n,COALESCE(SUM(amount_cents),0) AS amount,COALESCE(SUM(gst_cents),0) AS gst FROM bas_transactions",{},o);
    missing=queryExecute("SELECT COUNT(*) AS n FROM bas_transactions t LEFT JOIN bas_categories c ON c.id=t.category_id WHERE c.id IS NULL",{},o);
    if(before.n[1]!=after.n[1] || before.amount[1]!=after.amount[1] || before.gst[1]!=after.gst[1] || missing.n[1]>0)throw(type="Migration.Integrity",message="Post-migration verification failed.");
    writeOutput(serializeJSON({transactionsPreserved=after.n[1],unmapped=missing.n[1],verified=true}));
    '''))
