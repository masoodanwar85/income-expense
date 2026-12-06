import unittest
from cf_support import execute

class CategoryIdTest(unittest.TestCase):
    def test_id_reference_and_renames(self):
        result=execute('''
        o={datasource="basDSN"};checks=[];
        function check(value,label){if(!value)throw(type="Test.Assertion",message=label);arrayAppend(checks,label);}
        try{
            fk=queryExecute("SELECT COLUMN_NAME,REFERENCED_TABLE_NAME,REFERENCED_COLUMN_NAME FROM information_schema.KEY_COLUMN_USAGE WHERE CONSTRAINT_SCHEMA=DATABASE() AND TABLE_NAME='bas_transactions' AND CONSTRAINT_NAME='fk_bas_transactions_category_id'",{},o);
            check(fk.recordCount==1 && fk.COLUMN_NAME[1]=="category_id" && fk.REFERENCED_TABLE_NAME[1]=="bas_categories" && fk.REFERENCED_COLUMN_NAME[1]=="id","Transactions reference category ID, not name");
            cols=queryExecute("SHOW COLUMNS FROM bas_transactions LIKE 'category'",{},o);
            check(cols.recordCount==0,"Redundant category name column removed");
            ledger=new ledgerapp.model.Ledger(datasource="basDSN");
            transaction{try{
                admins=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},o);admin=admins.id[1];
                user=ledger.createUser(admin,"Category ID test",createUUID() & "@example.com","Category ID test 2468!","Category ID test 2468!");
                category=ledger.saveCategory(admin,"ID test " & left(createUUID(),8));
                tx=ledger.save(user.id,{type="income",date="2026-12-06",description="ID reference",categoryId=category.id,amount="100"});
                stored=queryExecute("SELECT category_id,updated_at FROM bas_transactions WHERE id=:id",{id={value=tx.id,cfsqltype="cf_sql_varchar"}},o);
                check(stored.category_id[1]==category.id,"Save persists category ID");
                renamed=category.name & " renamed";ledger.saveCategory(admin,renamed,category.id);
                joined=ledger.get(user.id,tx.id);
                check(joined.categoryId==category.id && joined.category==renamed,"Rename retains stable ID and reads new joined label");
                check(arrayLen(ledger.records(owner=user.id,search=renamed))==1,"Search joins current category label");
                check(ledger.getCategory(admin,category.id).usageCount==1,"Usage count uses ID reference");
                denied=false;try{ledger.save(user.id,{type="income",date="2026-12-06",description="Invalid ID",categoryId=createUUID(),amount="100"});}catch(Tracker.Validation e){denied=true;}
                check(denied,"Unknown category ID rejected");
                denied=false;try{ledger.save(user.id,{type="income",date="2026-12-06",description="Old name field",category=renamed,amount="100"});}catch(Tracker.Validation e){denied=true;}
                check(denied,"Name-only submissions are not accepted");
                denied=false;try{queryExecute("UPDATE bas_transactions SET category_id=:category WHERE id=:id",{category={value=createUUID(),cfsqltype="cf_sql_varchar"},id={value=tx.id,cfsqltype="cf_sql_varchar"}},o);}catch(database e){denied=true;}
                check(denied,"Database rejects orphan category IDs");
                denied=false;try{ledger.removeCategory(admin,category.id);}catch(Tracker.Validation e){denied=true;}
                check(denied,"Referenced categories cannot be deleted");
                ledger.remove(user.id,tx.id);ledger.removeCategory(admin,category.id);
            }finally{transaction action="rollback";}}
            writeOutput(serializeJSON({ok=true,checks=checks}));
        }catch(any e){cfheader(statuscode=500);writeOutput(serializeJSON({message=e.message,detail=e.detail}));}
        ''')
        self.assertTrue(result['ok'])
        self.assertEqual(len(result['checks']),10)

if __name__=='__main__':unittest.main(verbosity=2)
