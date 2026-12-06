import unittest, time
from test_http import Client
from cf_support import execute

class WorkspaceTest(unittest.TestCase):
    def test_private_preferences(self):
        result=execute('''
        try{
            workspace=new ledgerapp.model.Workspace(datasource="basDSN");l=new ledgerapp.model.Ledger(datasource="basDSN");o={datasource="basDSN"};
            transaction{try{
                q=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},o);
                a=l.createUser(q.id[1],"Workspace A",createUUID() & "@example.com","Workspace test 2468!","Workspace test 2468!");
                b=l.createUser(q.id[1],"Workspace B",createUUID() & "@example.com","Workspace test 2468!","Workspace test 2468!");
                p=workspace.preferences(a.id);
                if(!p.gigEnabled || !p.primaryEnabled || !p.superEnabled || p.defaultModule!="gig")throw(message="Default workspace choices");
                workspace.save(a.id,{gigEnabled="0",primaryEnabled="1",superEnabled="1",defaultModule="primary"});
                p=workspace.preferences(a.id);
                if(p.gigEnabled || !p.primaryEnabled || p.defaultModule!="primary")throw(message="Saved preference mismatch");
                if(workspace.preferences(b.id).defaultModule!="gig")throw(message="Preferences leaked to another user");
                denied=false;try{workspace.save(a.id,{gigEnabled="0",primaryEnabled="0",superEnabled="0",defaultModule="primary"});}catch(Tracker.Validation e){denied=true;}
                if(!denied)throw(message="All modules disabled was accepted");
                denied=false;try{workspace.save(a.id,{gigEnabled="1",primaryEnabled="0",superEnabled="0",defaultModule="super"});}catch(Tracker.Validation e){denied=true;}
                if(!denied)throw(message="Hidden default module accepted");
                fresh=new ledgerapp.model.Workspace(datasource="basDSN");
                if(fresh.preferences(a.id).defaultModule!="primary")throw(message="Preferences did not persist");
            }finally{transaction action="rollback";}}
            writeOutput(serializeJSON({ok=true}));
        }catch(any e){cfheader(statuscode=500);writeOutput(serializeJSON({message=e.message,detail=e.detail}));}
        ''')
        self.assertTrue(result['ok'])

class WorkspaceHttpTest(unittest.TestCase):
    def test_landing_and_display_preferences(self):
        email=f'workspace-http-{time.time_ns()}@example.com'
        fixture=execute("""l=new ledgerapp.model.Ledger(datasource="basDSN");q=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},{datasource="basDSN"});u=l.createUser(q.id[1],"Workspace HTTP","EMAIL","Workspace test 2468!","Workspace test 2468!");writeOutput(serializeJSON({id=u.id}));""".replace('EMAIL',email))
        self.addCleanup(lambda:execute('queryExecute("DELETE FROM bas_users WHERE id=:id",{id={value="'+fixture['id']+'",cfsqltype="cf_sql_varchar"}},{datasource="basDSN"});writeOutput(serializeJSON({ok=true}));'))
        a=Client()
        self.assertIn('Your money, at a glance',a.post('auth.login',email=email,password='Workspace test 2468!')[1])
        self.assertEqual(a.request('workspace.save')[0],405)
        self.assertEqual(a.request('workspace.save',dict(defaultModule='primary'))[0],403)
        self.assertIn('at least one',a.post('workspace.save',defaultModule='primary')[1])
        self.assertIn('must be visible',a.post('workspace.save',gigEnabled='1',defaultModule='super')[1])
        status,html=a.post('workspace.save',primaryEnabled='1',defaultModule='primary')
        self.assertEqual(status,200)
        self.assertIn('Workspace preferences saved',html)
        self.assertNotIn('href="index.cfm?action=main.default"',html)
        self.assertNotIn('href="index.cfm?action=superannuation.default"',html)
        self.assertIn('Primary income',html)
        self.assertIn('private payslip history',a.request('workspace.default')[1])
        # Display preferences do not remove financial access or data.
        self.assertIn('Your money, at a glance',a.request('main.default')[1])
        self.assertIn('Superannuation',a.request('superannuation.default')[1])
        a.post('auth.logout')
        self.assertIn('private payslip history',a.post('auth.login',email=email,password='Workspace test 2468!')[1])
        a.post('workspace.save',gigEnabled='1',primaryEnabled='1',superEnabled='1',defaultModule='gig')
        self.assertIn('Your money, at a glance',a.request('workspace.default')[1])

if __name__=='__main__':unittest.main(verbosity=2)
