import unittest, time, csv, io, re
from html import unescape
from test_http import Client, BASE
import urllib.parse
from cf_support import execute

class BasTest(unittest.TestCase):
    def test_periods_and_gst(self):
        result=execute('''
        function cat(required string name) { var q=queryExecute("SELECT id FROM bas_categories WHERE name=:name",{name={value=arguments.name,cfsqltype="cf_sql_varchar"}},{datasource="basDSN"});return q.id[1]; }
        checks=[];function check(value,label){if(!value)throw(type="Test.Assertion",message=label);arrayAppend(checks,label);}
        try{
            periods=new ledgerapp.model.Period();
            q=periods.resolve({period="quarterly",fy="2026",quarter="1"},createDate(2027,1,1));
            check(dateFormat(q.startDate,"yyyy-mm-dd")=="2026-07-01" && dateFormat(q.endDate,"yyyy-mm-dd")=="2026-10-01","Q1 boundaries");
            q=periods.resolve({period="quarterly",fy="2026",quarter="3"},now());
            check(dateFormat(q.startDate,"yyyy-mm-dd")=="2027-01-01" && dateFormat(q.endDate,"yyyy-mm-dd")=="2027-04-01","Q3 crosses calendar year");
            q=periods.resolve({period="annual",fy="2026"},now());
            check(dateFormat(q.startDate,"yyyy-mm-dd")=="2026-07-01" && dateFormat(q.endDate,"yyyy-mm-dd")=="2027-07-01","July June annual boundaries");
            q=periods.resolve({period="quarterly"},createDate(2026,6,30));
            check(q.fy==2025 && q.quarter==4,"June current financial year and quarter");
            q=periods.resolve({period="quarterly"},createDate(2026,7,1));
            check(q.fy==2026 && q.quarter==1,"July financial year rollover");
            q=periods.resolve({period="monthly",month="2028-02"},now());
            check(dateDiff("d",q.startDate,q.endDate)==29,"Leap February");
            q=periods.resolve({period="quarterly",fy="garbage",quarter="99",month="bad"},createDate(2026,12,5));
            check(q.fy==2026 && q.quarter==2,"Invalid selector values fall back safely");
            ledger=new ledgerapp.model.Ledger(datasource="basDSN");opts={datasource="basDSN"};
            transaction{try{
                admins=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},opts);admin=admins.id[1];
                owner=ledger.createUser(admin,"BAS test",createUUID() & "@example.com","Reporting test 2468!","Reporting test 2468!");
                income=ledger.save(owner.id,{type="income",date="2026-07-01",description="Start of Q1",categoryId=cat("Freelance"),amount="1000.05"});
                expense=ledger.save(owner.id,{type="expense",date="2026-09-30",description="End of Q1",categoryId=cat("Shopping"),amount="100",expenseGst="10.01",claimablePercent="50"});
                check(expense.claimableBasisPoints==5000 && expense.gstCents==1001 && expense.claimableGstCents==501 && expense.gstReviewed,"Expense GST and half-up partial credit");
                ledger.save(owner.id,{type="income",date="2026-10-01",description="Outside quarter",categoryId=cat("Freelance"),amount="200"});
                ledger.save(owner.id,{type="expense",date="2026-08-01",description="Needs review",categoryId=cat("Shopping"),amount="20"});
                q=periods.resolve({period="quarterly",fy="2026",quarter="1"},now());
                rows=ledger.records(owner=owner.id,startDate=q.startDate,endDate=q.endDate);
                total=ledger.totals(rows);
                check(arrayLen(rows)==3,"Range includes first and last day, excludes next quarter");
                check(total.income==100005 && total.expenses==12000 && total.gst==10001,"Income and expense totals");
                check(total.gstPaid==1001 && total.claimableGst==501 && total.netGst==9500 && total.pendingGst==1,"GST paid, credits, net GST, review status");
                check(ledger.get(owner.id,expense.id).claimableGstCents==501,"Expense credit persists");
                denied=false;try{ledger.save(owner.id,{type="expense",date="2026-09-30",description="Invalid",categoryId=cat("Shopping"),amount="10",expenseGst="1",claimablePercent="101"});}catch(Tracker.Validation e){denied=true;}
                check(denied,"Percentage over 100 rejected");
                denied=false;try{ledger.save(owner.id,{type="expense",date="2026-09-30",description="Invalid",categoryId=cat("Shopping"),amount="10",expenseGst="-1",claimablePercent="50"});}catch(Tracker.Validation e){denied=true;}
                check(denied,"Negative expense GST rejected");
                ledger.save(owner.id,{id=expense.id,type="income",date="2026-09-30",description="Changed to income",categoryId=cat("Freelance"),amount="100"});
                changed=ledger.get(owner.id,expense.id);
                check(changed.gstCents==1000 && changed.claimableGstCents==0 && changed.gstReviewed,"Changing type clears expense credits");
            }finally{transaction action="rollback";}}
            writeOutput(serializeJSON({ok=true,checks=checks}));
        }catch(any e){cfheader(statuscode=500);writeOutput(serializeJSON({message=e.message,detail=e.detail}));}
        ''')
        self.assertTrue(result['ok'])
        self.assertEqual(len(result['checks']),15)

class BasHttpTest(unittest.TestCase):
    def test_reporting_and_exports(self):
        email=f'bas-http-{time.time_ns()}@example.com'
        fixture=execute("""ledger=new ledgerapp.model.Ledger(datasource="basDSN");q=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},{datasource="basDSN"});u=ledger.createUser(q.id[1],"BAS HTTP test","EMAIL","Reporting test 2468!","Reporting test 2468!");writeOutput(serializeJSON({id=u.id}));""".replace('EMAIL',email))
        def cleanup():
            execute('p={id={value="'+fixture['id']+'",cfsqltype="cf_sql_varchar"}};o={datasource="basDSN"};queryExecute("DELETE FROM bas_transactions WHERE user_id=:id",p,o);queryExecute("DELETE FROM bas_users WHERE id=:id",p,o);writeOutput(serializeJSON({ok=true}));')
        self.addCleanup(cleanup)
        client=Client()
        self.assertIn('Your money, at a glance',client.post('auth.login',email=email,password='Reporting test 2468!')[1])
        def save(**fields):
            fields.setdefault('category','Freelance')
            status,html=client.post('transactions.save',**fields)
            self.assertEqual(status,200)
            self.assertIn('Transaction saved',html)
            return re.search(r'action=transactions.edit(?:&amp;|&)id=([^"&]+)',html).group(1)
        save(type='income',date='2026-07-01',description='Quarter income',amount='1000.05')
        save(type='expense',date='2026-09-30',description='Quarter expense',amount='100',expenseGst='10.01',claimablePercent='50')
        save(type='expense',date='2026-08-01',description='Unreviewed expense',amount='20')
        save(type='income',date='2026-10-01',description='Next quarter income',amount='200')
        period=dict(period='quarterly',fy='2026',quarter='1')
        status,html=client.request('main.default',**period)
        self.assertEqual(status,200)
        self.assertIn('Q1 · FY 2026',unescape(html))
        self.assertIn('1,000.05',html)
        self.assertIn('GST paid',html)
        self.assertIn('provisional',html)
        self.assertNotIn('Next quarter income',html)
        status,html=client.request('main.reports',**period)
        self.assertEqual(status,200)
        self.assertIn('Claimable GST credits',html)
        self.assertIn('95.00',html)
        self.assertIn('01 Jul 2026',html)
        self.assertIn('30 Sep 2026',html)
        _,body=client.request('main.export',**period)
        summary=dict(list(csv.reader(io.StringIO(body)))[1:])
        self.assertIn('text/csv',client.headers['Content-Type'])
        self.assertEqual(summary['Income excluding GST'],'1000.05')
        self.assertEqual(summary['GST paid'],'10.01')
        self.assertEqual(summary['Claimable GST credits (entered)'],'5.01')
        self.assertEqual(summary['Expense entries requiring GST review'],'1')
        self.assertEqual(summary['End date'],'2026-09-30')
        _,body=client.request('transactions.export',**period)
        details=list(csv.DictReader(io.StringIO(body)))
        self.assertEqual(len(details),3)
        self.assertNotIn('Next quarter income',body)
        self.assertIn('Needs review',body)
        _,html=client.request('transactions.default',gstReview='pending',**period)
        self.assertIn('Unreviewed expense',html)
        self.assertNotIn('Quarter expense',html)
        _,html=client.request('main.reports',period='annual',fy='2026')
        self.assertIn('1,200.05',html)
        self.assertIn('30 Jun 2027',html)
        _,body=client.request('main.export',period='monthly',month='2026-09')
        self.assertEqual(dict(list(csv.reader(io.StringIO(body)))[1:])['Expenses excluding GST'],'100.00')
        _,html=client.request('transactions.default',period='monthly',month='2026-09')
        link=unescape(re.search(r'href="([^"]+)"[^>]*>↓ Export CSV',html).group(1))
        self.assertEqual(urllib.parse.parse_qs(urllib.parse.urlparse(link).query)['month'],['2026-09'])
        with client.opener.open(urllib.parse.urljoin(BASE,link)) as response:
            exported=list(csv.DictReader(io.StringIO(response.read().decode())))
        self.assertEqual(len(exported),1)
        self.assertEqual(exported[0]['Description'],'Quarter expense')
        self.assertEqual(client.request('main.reports',period='quarterly',fy='invalid',quarter='99')[0],200)
        # An unrelated anonymous session cannot export financial records.
        self.assertIn('Welcome back',Client().request('main.export',**period)[1])

if __name__=='__main__':unittest.main(verbosity=2)
