"""Category persistence/integrity checks against MySQL; all fixture data rolls back."""
import unittest, time, re, json
from html import unescape
from test_http import Client
from cf_support import execute

class CategoryTest(unittest.TestCase):
    def test_shared_category_permissions(self):
        result=execute("""
        ledger=new ledgerapp.model.Ledger(datasource="basDSN");opts={datasource="basDSN"};checks=[];
        function check(value,label){if(!value)throw(type="Test.Assertion",message=label);arrayAppend(checks,label);}
        try{transaction{try{
            admins=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},opts);admin=admins.id[1];
            user=ledger.createUser(admin,"Shared category test",createUUID() & "@example.com","Category test 2468!","Category test 2468!");
            denied=false;try{ledger.saveCategory(user.id,"Forbidden");}catch(Tracker.Forbidden e){denied=true;}
            check(denied,"Ordinary user cannot create categories");
            name="Shared " & left(createUUID(),8);item=ledger.saveCategory(admin,name);
            check(arrayFind(ledger.categories(user.id),name)>0,"Admin category is available to other users");
            check(ledger.getCategory(admin,item.id).name==name,"Super Admin can read category details");
            denied=false;try{ledger.listCategories(user.id);}catch(Tracker.Forbidden e){denied=true;}
            check(denied,"Category management list is restricted");
            denied=false;try{ledger.getCategory(user.id,item.id);}catch(Tracker.Forbidden e){denied=true;}
            check(denied,"Category management details are restricted");
            denied=false;try{ledger.saveCategory(user.id,"Stolen",item.id);}catch(Tracker.Forbidden e){denied=true;}
            check(denied,"Ordinary user cannot rename categories");
            denied=false;try{ledger.removeCategory(user.id,item.id);}catch(Tracker.Forbidden e){denied=true;}
            check(denied,"Ordinary user cannot delete categories");
            denied=false;try{ledger.saveCategory(admin,lcase(name));}catch(Tracker.Validation e){denied=true;}
            check(denied,"Shared category names are unique case-insensitively");
            tx=ledger.save(user.id,{type="expense",date="2026-12-05",description="Shared expense",categoryId=item.id,amount="25.50"});
            check(ledger.getCategory(admin,item.id).usageCount==1,"Usage includes ordinary user transactions");
            renamed=name & " new";ledger.saveCategory(admin,renamed,item.id);
            check(ledger.get(user.id,tx.id).category==renamed,"Admin rename updates ordinary user transactions");
            ledger.saveCategory(admin,lcase(renamed),item.id);
            check(compare(ledger.get(user.id,tx.id).category,lcase(renamed))==0,"Case-only rename updates transactions");
            denied=false;try{ledger.removeCategory(admin,item.id);}catch(Tracker.Validation e){denied=true;}
            check(denied,"Used shared category cannot be deleted");
            ledger.remove(user.id,tx.id);ledger.removeCategory(admin,item.id);
            check(!arrayFind(ledger.categories(user.id),lcase(renamed)),"Deleted category disappears from all users' options");
        }finally{transaction action="rollback";}}writeOutput(serializeJSON({ok=true,checks=checks}));
        }catch(any e){cfheader(statuscode=500);writeOutput(serializeJSON({message=e.message,detail=e.detail}));}
        """)
        self.assertTrue(result['ok'])
        self.assertEqual(len(result['checks']),13)

if __name__=='__main__':unittest.main(verbosity=2)
