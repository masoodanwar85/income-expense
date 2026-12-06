"""Black-box checks against a running ColdFusion instance; creates fictional accounts."""
from cf_support import execute
import json
from html import unescape
import http.cookiejar, os, re, time, unittest, urllib.request, urllib.parse, urllib.error

BASE = os.environ.get('TRACKER_URL', 'http://localhost:8500/bas/index.cfm')

class Client:
    def __init__(self):
        self.opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
    def request(self, action='main.default', data=None, **query):
        url = BASE + '?' + urllib.parse.urlencode(dict(action=action, **query))
        req = urllib.request.Request(url, None if data is None else urllib.parse.urlencode(data).encode())
        try:
            with self.opener.open(req) as response:
                self.headers = response.headers
                return response.status, response.read().decode()
        except urllib.error.HTTPError as error:
            with error:
                return error.code, error.read().decode()
    def token(self, action='main.default'):
        status, html = self.request(action)
        match = re.search(r'name="csrf" value="([^"]+)"', html)
        assert match, f'CSRF field absent: status {status}, {html[:150]}'
        return match.group(1)
    def post(self, action, **fields):
        if action == 'transactions.save' and 'category' in fields:
            selected_name = fields.pop('category')
            status, html = self.request('transactions.edit')
            select = re.search(r'<select id="category"[^>]*>(.*?)</select>', html, re.S)
            assert status == 200 and select, 'Transaction category selector is unavailable'
            options = {unescape(label): unescape(value) for value,label in re.findall(r'<option value="([^"]*)"[^>]*>(.*?)</option>', select.group(1), re.S)}
            fields['categoryId'] = options[selected_name]
        fields['csrf'] = self.token()
        return self.request(action, fields)

class TrackerTest(unittest.TestCase):
    def test_private_tracker(self):
        a, b = Client(), Client()
        stamp = str(time.time_ns())
        password='Test password 2468!'
        emails=[f'{stamp}{suffix}@example.com' for suffix in ['a','b']]
        # Local-only fixture setup uses the same admin-authorized service as the UI.
        fixture=execute("""ledger=new ledgerapp.model.Ledger(datasource="basDSN");
            admins=queryExecute("SELECT id FROM bas_users WHERE role='super_admin'",{},{datasource="basDSN"});
            ids=[];for(email in ["EMAIL_A","EMAIL_B"]) {
                user=ledger.createUser(admins.id[1],"HTTP test",email,"Test password 2468!","Test password 2468!");
                arrayAppend(ids,user.id);
            }writeOutput(serializeJSON({ids=ids}));""".replace('EMAIL_A',emails[0]).replace('EMAIL_B',emails[1]))
        def cleanup():
            ids=json.dumps(fixture['ids']).replace("'","''")
            body="ids=deserializeJSON('"+ids+"'); for(id in ids) { p={id={value=id,cfsqltype=\"cf_sql_varchar\"}};queryExecute(\"DELETE FROM bas_transactions WHERE user_id=:id\",p,{datasource=\"basDSN\"});queryExecute(\"DELETE FROM bas_users WHERE id=:id\",p,{datasource=\"basDSN\"}); }writeOutput(serializeJSON({ok=true}));"
            execute(body)
        self.addCleanup(cleanup)
        anonymous=Client()
        self.assertEqual(anonymous.request('auth.register')[0],404)
        self.assertEqual(anonymous.request('auth.register',dict(csrf=anonymous.token(),name='Blocked',email='blocked@example.com',password=password,confirm=password))[0],404)
        for client,email in [(a,emails[0]),(b,emails[1])]:
            status,html=client.post('auth.login',email=email,password=password)
            self.assertEqual(status,200)
            self.assertNotIn('Debugging Information',html)
            self.assertIn('Your money, at a glance',html)
            self.assertNotIn('action=users.default',html)
            self.assertEqual(client.request('users.default')[0],403)
            self.assertNotIn('action=categories.default',html)
            self.assertEqual(client.request('categories.default')[0],403)
            self.assertEqual(client.request('categories.edit')[0],403)
            self.assertEqual(client.post('categories.save',name='Unauthorized category')[0],403)
            self.assertEqual(client.post('categories.delete',id='guessed-id')[0],403)
            transaction_form=client.request('transactions.edit')[1]
            self.assertIn('Freelance',transaction_form)
            self.assertNotIn('Manage categories',transaction_form)
            self.assertEqual(client.post('users.create',name='Forbidden',email='forbidden@example.com',password=password,confirm=password,role='super_admin')[0],403)
        self.assertEqual(a.request('main.default', month='1900-01')[0], 200)
        self.assertEqual(a.request('main.reports', month='1900-01')[0], 200)
        self.assertEqual(a.request('transactions.save', dict(description='No token'))[0], 403)
        self.assertEqual(a.request('transactions.delete', dict(csrf=b.token(), id='fake'))[0], 403)
        self.assertEqual(a.request('transactions.delete', id='fake')[0], 405)
        for amount in ['0', '-2', '1.234', '1e3']:
            status, html = a.post('transactions.save', type='income', date='2026-12-04', description='Invalid', category='Freelance', amount=amount)
            self.assertIn('Enter a positive amount', html)
        status, html = a.post('transactions.save', type='income', date='2026-02-30', description='Invalid', category='Freelance', amount='10')
        self.assertIn('Enter a valid date', html)
        status, html = a.post('transactions.save', type='income', date='2026-12-04', description='Client <script>alert(1)</script>', category='Freelance', amount='1000.05', notes='Private note')
        self.assertEqual(status, 200)
        _, html = a.request('transactions.default', month='2026-12')
        self.assertIn('1,000.05', html)
        self.assertIn('100.01', html)
        self.assertIn('1,100.06', a.request('main.reports', month='2026-12')[1])
        self.assertNotIn('1,000.05', a.request('transactions.default', month='2026-11')[1])
        self.assertNotIn('1,000.05', a.request('transactions.default', type='expense')[1])
        self.assertNotIn('<script>alert(1)</script>', html)
        match = re.search(r'action=transactions.edit(?:&amp;|&)id=([^"&]+)', html)
        self.assertIsNotNone(match, html[:300])
        record_id = match.group(1)
        self.assertNotIn('Client &lt;script&gt;', b.request('transactions.default', month='2026-12')[1])
        self.assertEqual(b.request('transactions.edit', id=record_id)[0], 404)
        self.assertEqual(b.post('transactions.delete', id=record_id)[0], 404)
        self.assertEqual(b.post('transactions.save', id=record_id, type='income', date='2026-12-04', description='Stolen', category='Freelance', amount='2')[0], 404)
        status, html = a.post('transactions.save', id=record_id, type='expense', date='2026-12-04', description='Updated purchase', category='Shopping', amount='25.50')
        self.assertEqual(status, 200)
        self.assertIn('Updated purchase', a.request('transactions.default', month='2026-12')[1])
        _, csv = a.request('transactions.export', month='2026-12')
        self.assertIn('25.50', csv)
        self.assertIn('text/csv', a.headers['Content-Type'])
        self.assertNotIn('Debugging Information', csv)
        a.post('transactions.save', id=record_id, type='expense', date='2026-12-04', description='=1+1', category='Shopping', amount='0.05')
        self.assertIn("\"'=1+1\"", a.request('transactions.export')[1])
        a.post('transactions.delete', id=record_id)
        self.assertNotIn('Updated purchase', a.request('transactions.default', month='2026-12')[1])
        self.assertEqual(a.request('auth.logout')[0], 405)
        a.post('auth.logout')
        self.assertIn('Welcome back', a.request()[1])
        status, html = a.post('auth.login', email=f'{stamp}a@example.com', password='wrong password')
        self.assertIn('Email or password is incorrect', html)
        status, html = a.post('auth.login', email=f'{stamp}a@example.com', password='Test password 2468!')
        self.assertIn('Your money, at a glance', html)

        stale=Client()
        stale.post('auth.login',email=emails[0],password=password)
        self.assertEqual(a.request('profile.password')[0],405)
        self.assertEqual(a.request('profile.password',dict(password='No csrf'))[0],403)
        self.assertIn('Current password is incorrect',a.post('profile.password',currentPassword='wrong',password='Changed password 2468!',confirm='Changed password 2468!')[1])
        self.assertIn('Your passwords do not match',a.post('profile.password',currentPassword=password,password='Changed password 2468!',confirm='Other password 2468!')[1])
        self.assertIn('Password changed',a.post('profile.password',currentPassword=password,password='Changed password 2468!',confirm='Changed password 2468!',userId=fixture['ids'][1])[1])
        self.assertIn('Welcome back',stale.request()[1])
        a.post('auth.logout')
        self.assertIn('Email or password is incorrect',a.post('auth.login',email=emails[0],password=password)[1])
        self.assertIn('Your money, at a glance',a.post('auth.login',email=emails[0],password='Changed password 2468!')[1])
        b.post('auth.logout')
        self.assertIn('Your money, at a glance',b.post('auth.login',email=emails[1],password=password)[1])

    @unittest.skipUnless(os.environ.get('LEDGER_TEST_ADMIN_PASSWORD'),'Set LEDGER_TEST_ADMIN_PASSWORD to check admin screens')
    def test_admin_screens(self):
        admin=Client()
        email=os.environ.get('LEDGER_TEST_ADMIN_EMAIL','peter.tanswell@cleverminds.com.au')
        status,html=admin.post('auth.login',email=email,password=os.environ['LEDGER_TEST_ADMIN_PASSWORD'])
        self.assertEqual(status,200)
        self.assertIn('action=users.default',html)
        self.assertIn('Create user',admin.request('users.default')[1])
        self.assertIn('Change password',admin.request('profile.default')[1])
        self.assertEqual(admin.request('users.create')[0],405)
        self.assertEqual(admin.request('auth.register')[0],404)
        self.assertIn('Enter a valid email',admin.post('users.create',name='Invalid',email='not-an-email',password='Test password 2468!',confirm='Test password 2468!')[1])
        test_email=f'admin-created-{time.time_ns()}@example.com'
        self.addCleanup(lambda: execute('queryExecute("DELETE FROM bas_users WHERE email=:email",{email={value="'+test_email+'",cfsqltype="cf_sql_varchar"}},{datasource="basDSN"});writeOutput(serializeJSON({ok=true}));'))
        status,html=admin.post('users.create',name='Admin created test',email=test_email,password='Created password 2468!',confirm='Created password 2468!',role='super_admin')
        self.assertEqual(status,200)
        self.assertIn('User created',html)
        person=Client()
        self.assertIn('Your money, at a glance',person.post('auth.login',email=test_email,password='Created password 2468!')[1])
        self.assertEqual(person.request('users.default')[0],403)
        admin.post('auth.logout')

    def test_storage_denied(self):
        with self.assertRaises(urllib.error.HTTPError) as caught:
            urllib.request.urlopen(BASE.rsplit('/',1)[0]+'/storage/ledger.cfm')
        self.assertEqual(caught.exception.code, 404)
        caught.exception.close()

if __name__ == '__main__': unittest.main(verbosity=2)
