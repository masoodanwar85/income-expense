import unittest
from cf_support import execute

class SuperannuationTest(unittest.TestCase):
    def test_private_accounts_balances_and_movements(self):
        result=execute('''
        checks=[];function check(v,label){if(!v)throw(message=label);arrayAppend(checks,label);}
        try { transaction { try {
            s=new ledgerapp.model.Superannuation(datasource="basDSN");l=new ledgerapp.model.Ledger(datasource="basDSN");o={datasource="basDSN"};q=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},o);admin=q.id[1];
            u=l.createUser(admin,"Super test",createUUID() & "@example.com","Super testing 2468!","Super testing 2468!");
            f=s.saveFund(admin,{name="Fixture fund"});a=s.saveAccount(u.id,{fundId=f.id,label="My fund"});
            check(!s.accounts(u.id)[1].valued,"Unvalued account");
            snap=s.saveSnapshot(u.id,{accountId=a.id,date="2026-07-15",amount="1000",notes=""});
            for(d in ["2026-07-14","2026-07-15","2026-07-16"])s.saveMovement(u.id,{accountId=a.id,date=d,type="employer_contribution",description="Contribution",amount="10"});
            rows=s.accounts(u.id);check(rows[1].balanceCents==100000 && rows[1].estimateCents==101000,"Only strictly later movements adjust balance");
            check(arrayLen(s.movements(u.id,createDate(2026,7,15),createDate(2026,7,17)))==2,"Period boundaries");
            s.saveAccount(u.id,{id=a.id,fundId=f.id,label="Renamed",notes="Updated"});check(s.getAccount(u.id,a.id).label=="Renamed","Account update");
            s.saveSnapshot(u.id,{id=snap.id,accountId=a.id,date="2026-07-15",amount="1100"});check(s.accounts(u.id)[1].estimateCents==111000,"Snapshot update recomputes estimate");
            temp=s.saveMovement(u.id,{accountId=a.id,date="2026-07-17",type="fee",description="Fee",amount="1.23"});
            check(s.accounts(u.id)[1].estimateCents==110877,"Outflow reduces estimate");
            s.saveMovement(u.id,{id=temp.id,accountId=a.id,date="2026-07-17",type="personal_contribution",description="Updated contribution",amount="2.34"});
            check(s.getMovement(u.id,temp.id).amountCents==234,"Movement update preserves cents");s.removeMovement(u.id,temp.id);
            denied=false;try{s.getSnapshot(admin,snap.id);}catch(Tracker.NotFound e){denied=true;}check(denied,"Admin cannot read private snapshots");
            denied=false;try{s.getMovement(admin,s.movements(u.id,createDate(2026,7,1),createDate(2026,8,1))[1].id);}catch(Tracker.NotFound e){denied=true;}check(denied,"Admin cannot read private movements");
            denied=false;try{s.getAccount(admin,a.id);}catch(Tracker.NotFound e){denied=true;}check(denied,"Admin cannot read private accounts");
            denied=false;try{s.saveMovement(admin,{accountId=a.id,date="2026-07-16",type="fee",description="Forged",amount="1"});}catch(Tracker.NotFound e){denied=true;}check(denied,"Forged account rejected");
            denied=false;try{queryExecute("INSERT INTO bas_super_snapshots(id,user_id,account_id,entry_date,amount_cents) VALUES(:id,:owner,:account,'2026-08-01',1)",{id={value=createUUID(),cfsqltype="cf_sql_varchar"},owner={value=admin,cfsqltype="cf_sql_varchar"},account={value=a.id,cfsqltype="cf_sql_varchar"}},o);}catch(database e){denied=true;}check(denied,"Database enforces snapshot ownership");
            denied=false;try{queryExecute("INSERT INTO bas_super_movements(id,user_id,account_id,entry_date,amount_cents,movement_type,description) VALUES(:id,:owner,:account,'2026-08-01',1,'fee','Forged')",{id={value=createUUID(),cfsqltype="cf_sql_varchar"},owner={value=admin,cfsqltype="cf_sql_varchar"},account={value=a.id,cfsqltype="cf_sql_varchar"}},o);}catch(database e){denied=true;}check(denied,"Database enforces movement ownership");
            denied=false;try{s.removeAccount(u.id,a.id);}catch(Tracker.Validation e){denied=true;}check(denied,"Used account protected");
            denied=false;try{s.removeFund(admin,f.id);}catch(Tracker.Validation e){denied=true;}check(denied,"Used directory protected");
            denied=false;try{s.saveFund(u.id,{name="Forbidden"});}catch(Tracker.Forbidden e){denied=true;}check(denied,"Directory admin only");
            category=l.saveCategory(admin,"Super category " & left(createUUID(),8));
            linked=s.saveMovement(u.id,{accountId=a.id,date="2026-08-01",type="personal_contribution",description="Categorized contribution",amount="5",categoryId=category.id});
            check(l.getCategory(admin,category.id).usageCount==1,"Category usage includes super movements");
            denied=false;try{l.removeCategory(admin,category.id);}catch(Tracker.Validation e){denied=true;}check(denied,"Category used only by super movement protected");
            l.saveCategory(admin,category.name & " new",category.id);
            rows=s.movements(u.id,createDate(2026,8,1),createDate(2026,8,2));
            check(rows[1].category==category.name & " new","Super movement reads renamed category by stable ID");
        } finally {transaction action="rollback";} } writeOutput(serializeJSON({ok=true,checks=checks}));
        }catch(any e){cfheader(statuscode=500);writeOutput(serializeJSON({message=e.message,detail=e.detail,context=e.tagContext,checks=checks}));}
        ''')
        self.assertTrue(result['ok'])
        self.assertEqual(len(result['checks']),19)



class SuperannuationHttpTest(unittest.TestCase):
    def test_crud_periods_export_and_access(self):
        import time,re,csv,io
        from test_http import Client
        email=f'super-http-{time.time_ns()}@example.com'
        fixture=execute('''l=new ledgerapp.model.Ledger(datasource="basDSN");s=new ledgerapp.model.Superannuation(datasource="basDSN");q=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},{datasource="basDSN"});u=l.createUser(q.id[1],"Super HTTP","EMAIL","Super testing 2468!","Super testing 2468!");f=s.saveFund(q.id[1],{name="HTTP fixture fund"});writeOutput(serializeJSON({id=u.id,fund=f.id}));'''.replace('EMAIL',email))
        def cleanup():
            execute('''p={id={value="OWNER",cfsqltype="cf_sql_varchar"},fund={value="FUND",cfsqltype="cf_sql_varchar"}};o={datasource="basDSN"};for(t in ["bas_super_movements","bas_super_snapshots","bas_super_accounts"])queryExecute("DELETE FROM " & t & " WHERE user_id=:id",p,o);queryExecute("DELETE FROM bas_super_funds WHERE id=:fund",p,o);queryExecute("DELETE FROM bas_users WHERE id=:id",p,o);writeOutput(serializeJSON({ok=true}));'''.replace('OWNER',fixture['id']).replace('FUND',fixture['fund']))
        self.addCleanup(cleanup)
        c=Client();self.assertEqual(c.post('auth.login',email=email,password='Super testing 2468!')[0],200)
        self.assertEqual(c.request('funds.default')[0],403)
        self.assertEqual(c.request('superannuation.saveAccount')[0],405)
        self.assertEqual(c.request('superannuation.saveAccount',dict(fundId=fixture['fund'],label='No CSRF'))[0],403)
        for route in ['superannuation.default','superannuation.editAccount','superannuation.editSnapshot','superannuation.editMovement']:
            status,html=c.request(route);self.assertEqual(status,200,html[:500]);self.assertNotIn('Debugging Information',html)
        status,html=c.post('superannuation.saveAccount',fundId=fixture['fund'],label='HTTP private account',notes='Private fixture')
        self.assertEqual(status,200,html[:500]);self.assertIn('Superannuation record saved',html)
        account=re.search(r'action=superannuation.editAccount(?:&amp;|&)id=([^"&]+)',html).group(1)
        self.assertIn('estimate unavailable',html)
        self.assertEqual(c.post('superannuation.saveSnapshot',accountId=account,date='2026-07-15',amount='1000')[0],200)
        for day,description in [('2026-07-15','Included in reported'),('2026-07-16','After reported'),('2026-10-01','Outside quarter')]:
            status,html=c.post('superannuation.saveMovement',accountId=account,date=day,amount='10',type='employer_contribution',description=description)
            self.assertEqual(status,200,html[:500])
        status,html=c.request('superannuation.default',period='quarterly',fy='2026',quarter='1')
        self.assertEqual(status,200);self.assertIn('After reported',html);self.assertNotIn('Outside quarter',html)
        self.assertIn('1,020.00',html) # estimate is independent of selected flow period
        status,body=c.request('superannuation.export',period='quarterly',fy='2026',quarter='1')
        self.assertEqual(status,200);rows=list(csv.DictReader(io.StringIO(body)));self.assertEqual(len(rows),2)
        self.assertIn('text/csv',c.headers['Content-Type']);self.assertNotIn('Outside quarter',body)
        self.assertEqual(Client().request('superannuation.default')[0],200)
        status,html=c.post('superannuation.saveSnapshot',accountId=account,date='2026-02-30',amount='10')
        self.assertEqual(status,200);self.assertIn('Enter a valid date',html)
        status,html=c.post('superannuation.saveMovement',accountId=account,date='2026-07-01',amount='-1',type='fee',description='Invalid')
        self.assertEqual(status,200);self.assertIn('Enter an amount',html)
        status,html=c.post('superannuation.deleteAccount',id=account)
        self.assertEqual(status,200);self.assertIn("snapshots and movements first",html)
        _,html=c.request('superannuation.default',period='annual',fy='2026')
        movements=re.findall(r'action=superannuation.editMovement(?:&amp;|&)id=([^"&]+)',html)
        snapshots=re.findall(r'action=superannuation.editSnapshot(?:&amp;|&)id=([^"&]+)',html)
        for mid in movements:self.assertEqual(c.post('superannuation.deleteMovement',id=mid)[0],200)
        for sid in snapshots:self.assertEqual(c.post('superannuation.deleteSnapshot',id=sid)[0],200)
        status,html=c.post('superannuation.deleteAccount',id=account)
        self.assertEqual(status,200);self.assertNotIn('HTTP private account',html)

if __name__=='__main__':unittest.main(verbosity=2)
