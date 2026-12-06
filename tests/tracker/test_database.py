"""Exercise the real CF service and basDSN in a rolled-back database transaction.
Creates a temporary token-protected, loopback-only ColdFusion test endpoint and removes it.
"""
import json, os, pathlib, secrets, shutil, tempfile, unittest, urllib.request, urllib.error

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = os.environ.get('TRACKER_URL', 'http://localhost:8500/bas/index.cfm').rsplit('/', 1)[0]

class DatabaseTest(unittest.TestCase):
    def test_mysql_persistence_and_ownership(self):
        folder = pathlib.Path(tempfile.mkdtemp(prefix='_ledger_db_check_', dir=ROOT))
        token = secrets.token_hex(32)
        try:
            (folder / 'Application.cfc').write_text('''component {
                this.name="LedgerDatabaseChecks";
                this.mappings["/ledgerapp"]="''' + str(ROOT) + '''";
                function onRequestStart(target) {
                    cfsetting(showdebugoutput=false);
                    if (!listFind("127.0.0.1,::1,0:0:0:0:0:0:0:1",cgi.remote_addr) || !structKeyExists(url,"token") || compare(url.token,"''' + token + '''")!=0) {
                        cfheader(statuscode=404); abort;
                    }
                }
            }''')
            (folder / 'check.cfm').write_text('''<cfscript>
            cfcontent(type="application/json",reset=true);
            function cat(required string name) { var q=queryExecute("SELECT id FROM bas_categories WHERE name=:name",{name={value=arguments.name,cfsqltype="cf_sql_varchar"}},{datasource="basDSN"});return q.id[1]; }
            checks=[];
            function check(condition,label) {
                if (!condition) throw(type="Test.Assertion",message=label);
                arrayAppend(checks,label);
            }
            try {
                ledger=new ledgerapp.model.Ledger(datasource="basDSN");
                transaction {
                    try {
                        email=lcase(createUUID()) & "@example.com";
                        adminQuery=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},{datasource="basDSN"});
                        check(adminQuery.recordCount==1,"Exactly one Super Admin exists");
                        adminId=adminQuery.id[1];
                        owner=ledger.createUser(adminId,"DB test",email,"Database test 2468!","Database test 2468!");
                        other=ledger.createUser(adminId,"Other DB test",lcase(createUUID()) & "@example.com","Database test 2468!","Database test 2468!");
                        opts={datasource="basDSN"};
                        userQuery=queryExecute("SELECT password_hash,password_salt FROM bas_users WHERE id=:id",{id={value=owner.id,cfsqltype="cf_sql_varchar"}},opts);
                        check(userQuery.recordCount==1,"Account is inserted into bas_users");
                        check(userQuery.password_hash[1]!="Database test 2468!","Password is hashed");
                        duplicateRejected=false;
                        try { ledger.createUser(adminId,"Duplicate",uCase(email),"Database test 2468!","Database test 2468!"); } catch(Tracker.Validation e) { duplicateRejected=true; }
                        check(duplicateRejected,"Duplicate email is rejected case-insensitively");
                        denied=false;
                        try { ledger.createUser(owner.id,"Forbidden",lcase(createUUID()) & "@example.com","Database test 2468!","Database test 2468!"); } catch(Tracker.Forbidden e) { denied=true; }
                        check(denied,"Ordinary user cannot create accounts");
                        check(ledger.currentUser(owner.id).role=="user","Created accounts have ordinary role");
                        oldVersion=ledger.currentUser(owner.id).authVersion;
                        denied=false;
                        try { ledger.changePassword(owner.id,"wrong password","Changed password 2468!","Changed password 2468!"); } catch(Tracker.Validation e) { denied=true; }
                        check(denied,"Password change requires current password");
                        ledger.changePassword(owner.id,"Database test 2468!","Changed password 2468!","Changed password 2468!");
                        check(ledger.currentUser(owner.id).authVersion==oldVersion+1,"Password change increments session version");
                        denied=false;
                        try { ledger.authenticate(email,"Database test 2468!"); } catch(Tracker.Validation e) { denied=true; }
                        check(denied,"Old password stops working");
                        check(ledger.authenticate(email,"Changed password 2468!").id==owner.id,"New password works");
                        fields={type="income",date="2026-12-04",description="Literal 100%_ and O'Neil",categoryId=cat("Freelance"),amount="999999999.99",notes="Database check"};
                        item=ledger.save(owner.id,fields);
                        stored=queryExecute("SELECT amount_cents,gst_cents FROM bas_transactions WHERE id=:id",{id={value=item.id,cfsqltype="cf_sql_varchar"}},opts);
                        check(stored.recordCount==1 && stored.amount_cents[1]==99999999999 && stored.gst_cents[1]==10000000000,"BIGINT cents and GST persist exactly");
                        reloaded=new ledgerapp.model.Ledger(datasource="basDSN");
                        check(reloaded.authenticate(email,"Changed password 2468!").id==owner.id,"New service instance authenticates persisted account");
                        check(reloaded.get(owner.id,item.id).amountCents==99999999999,"New service instance reads persisted transaction");
                        check(arrayLen(ledger.records(owner.id,"2026-12","income","%_"))==1,"Search treats percent and underscore literally");
                        check(arrayLen(ledger.records(owner.id,"2026-12","income","' OR 1=1 --"))==0,"SQL injection search is treated as data");
                        check(arrayLen(ledger.records(owner.id,"2026-11"))==0,"Month filtering uses transaction dates");
                        check(arrayLen(ledger.records(other.id))==0,"Lists exclude other users' data");
                        denied=false;
                        try { ledger.get(other.id,item.id); } catch(Tracker.NotFound e) { denied=true; }
                        check(denied,"Cross-user read is denied");
                        fields.id=item.id;
                        denied=false;
                        try { ledger.save(other.id,fields); } catch(Tracker.NotFound e) { denied=true; }
                        check(denied,"Cross-user update is denied");
                        denied=false;
                        try { ledger.remove(other.id,item.id); } catch(Tracker.NotFound e) { denied=true; }
                        check(denied,"Cross-user delete is denied");
                        ledger.save(owner.id,fields);
                        check(ledger.get(owner.id,item.id).amountCents==99999999999,"Saving unchanged values succeeds");
                        fields.amount="0.05";fields.type="expense";
                        ledger.save(owner.id,fields);
                        stored=queryExecute("SELECT amount_cents,gst_cents FROM bas_transactions WHERE id=:id",{id={value=item.id,cfsqltype="cf_sql_varchar"}},opts);
                        check(stored.amount_cents[1]==5 && stored.gst_cents[1]==0,"Update persists to MySQL and clears expense GST");
                        ledger.remove(owner.id,item.id);
                        stored=queryExecute("SELECT id FROM bas_transactions WHERE id=:id",{id={value=item.id,cfsqltype="cf_sql_varchar"}},opts);
                        check(stored.recordCount==0,"Delete removes the database row");
                    } finally { transaction action="rollback"; }
                }
                writeOutput(serializeJSON({ok=true,checks=checks}));
            } catch(any e) {
                cfheader(statuscode=500);
                writeOutput(serializeJSON({ok=false,message=e.message,detail=e.detail}));
            }
            </cfscript>''')
            url = f'{BASE}/{folder.name}/check.cfm?token={token}'
            try:
                with urllib.request.urlopen(url, timeout=60) as response:
                    result = json.load(response)
            except urllib.error.HTTPError as error:
                with error:
                    self.fail(error.read().decode()[:2000])
            self.assertTrue(result.get('OK', result.get('ok')), result)
            self.assertGreaterEqual(len(result.get('CHECKS', result.get('checks', []))), 15)
        finally:
            shutil.rmtree(folder)

if __name__ == '__main__': unittest.main(verbosity=2)
