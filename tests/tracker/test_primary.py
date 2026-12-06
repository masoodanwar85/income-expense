import unittest
from cf_support import execute

class PrimaryTest(unittest.TestCase):
    def test_private_payslips(self):
        result=execute('''
        checks=[];function check(v,label){if(!v)throw(type="Test.Assertion",message=label);arrayAppend(checks,label);}
        try { transaction { try {
        ledger=new ledgerapp.model.Ledger(datasource="basDSN");service=new ledgerapp.model.PrimaryIncome(datasource="basDSN");
        admin=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},{datasource="basDSN"}).id[1];
        a=ledger.createUser(admin,"Primary test",createUUID()&"@example.com","Primary test 2468!","Primary test 2468!");
        b=ledger.createUser(admin,"Other primary",createUUID()&"@example.com","Primary test 2468!","Primary test 2468!");
        fields={employer="Employer",date="2026-09-30",periodStart="2026-09-01",periodEnd="2026-09-30",gross="1000.05",tax="200.01",deductions="20.02",employerSuper="100.01",notes="Private"};
        item=service.save(a.id,fields);check(item.netCents==78002,"Exact net cents excludes employer super");
        check(service.get(a.id,item.id).employerSuperCents==10001,"Figures persist");
        period=new ledgerapp.model.Period().resolve({period="quarterly",fy="2026",quarter="1"});
        outside=duplicate(fields);outside.date="2026-10-01";service.save(a.id,outside);
        rows=service.records(a.id,period.startDate,period.endDate);check(arrayLen(rows)==1,"Quarter end inclusive, next quarter excluded");
        total=service.totals(rows);check(total.gross==100005 && total.net==78002 && total.tax==20001 && total.deductions==2002 && total.employerSuper==10001,"Manual totals");
        check(arrayLen(service.records(b.id,period.startDate,period.endDate))==0,"Owner list isolated");
        for(op in ["get","save","remove"]){denied=false;try{if(op=="get")service.get(b.id,item.id);else if(op=="remove")service.remove(b.id,item.id);else{f=duplicate(fields);f.id=item.id;service.save(b.id,f);}}catch(Tracker.NotFound e){denied=true;}check(denied,"Foreign owner "&op&" denied");}
        for(change in [{gross="0"},{tax="-1"},{deductions="1001"},{employerSuper="1.001"},{date="2026-02-30"},{periodStart="2026-10-01"},{periodEnd=""},{employer=""}]){f=duplicate(fields);structAppend(f,change,true);denied=false;try{service.save(a.id,f);}catch(Tracker.Validation e){denied=true;}check(denied,"Invalid payslip rejected");}
        f=duplicate(fields);f.id=item.id;f.gross="2000";service.save(a.id,f);check(service.get(a.id,item.id).netCents==177997,"Historical edit");
        service.remove(a.id,item.id);denied=false;try{service.get(a.id,item.id);}catch(Tracker.NotFound e){denied=true;}check(denied,"Owned delete");
        }finally{transaction action="rollback";} }writeOutput(serializeJSON({ok=true,checks=checks}));
        }catch(any e){cfheader(statuscode=500);writeOutput(serializeJSON({message=e.message,detail=e.detail}));}
        ''')
        self.assertTrue(result['ok'])
        self.assertEqual(len(result['checks']),18)

class PrimaryHttpTest(unittest.TestCase):
    def test_payslip_http_and_export(self):
        import time, re, csv, io
        from test_http import Client
        email=f'primary-{time.time_ns()}@example.com'
        fixture=execute('''ledger=new ledgerapp.model.Ledger(datasource="basDSN");admin=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},{datasource="basDSN"}).id[1];u=ledger.createUser(admin,"Primary HTTP","EMAIL","Primary test 2468!","Primary test 2468!");writeOutput(serializeJSON({id=u.id}));'''.replace('EMAIL',email))
        self.addCleanup(lambda: execute('p={id={value="'+fixture['id']+'",cfsqltype="cf_sql_varchar"}};queryExecute("DELETE FROM bas_users WHERE id=:id",p,{datasource="basDSN"});writeOutput(serializeJSON({ok=true}));'))
        client=Client();self.assertEqual(client.post('auth.login',email=email,password='Primary test 2468!')[0],200)
        self.assertEqual(client.request('primary.save')[0],405)
        self.assertEqual(client.request('primary.save',dict(employer='No token'))[0],403)
        fields=dict(employer='=Private <b>',date='2026-09-30',gross='1000.05',tax='200.01',deductions='20.02',employerSuper='100.01',notes='=SUM(A1)')
        status,html=client.post('primary.save',**fields);self.assertEqual(status,200);self.assertIn('Payslip saved',html)
        period=dict(period='quarterly',fy='2026',quarter='1')
        status,html=client.request('primary.default',**period);self.assertEqual(status,200)
        self.assertIn('780.02',html);self.assertIn('&lt;b&gt;',html);self.assertNotIn('=Private <b>',html)
        record_id=re.search(r'action=primary.edit(?:&amp;|&)id=([^"&]+)',html).group(1)
        self.assertIn('2026-09-30',client.request('primary.edit',id=record_id)[1])
        _,body=client.request('primary.export',**period);rows=list(csv.DictReader(io.StringIO(body)))
        self.assertEqual(len(rows),1);self.assertEqual(rows[0]['Net pay'],'780.02');self.assertTrue(rows[0]['Employer or source'].startswith("'="));self.assertTrue(rows[0]['Notes'].startswith("'="))
        self.assertEqual(len(list(csv.DictReader(io.StringIO(client.request('primary.export',period='monthly',month='2026-10')[1])))),0)
        self.assertIn('Welcome back',Client().request('primary.export',**period)[1])
        self.assertIn('cannot exceed gross',client.post('primary.save',**dict(fields,tax='2000'))[1])
        self.assertIn('Payslip deleted',client.post('primary.delete',id=record_id)[1])
        self.assertEqual(client.request('primary.edit',id=record_id)[0],404)

if __name__=='__main__': unittest.main(verbosity=2)

