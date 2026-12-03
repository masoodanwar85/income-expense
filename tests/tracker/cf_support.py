"""Short-lived, token-protected local CF endpoints for integration checks/setup."""
import contextlib, json, os, pathlib, secrets, shutil, tempfile, urllib.request, urllib.error
ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = os.environ.get('TRACKER_URL', 'http://localhost:8500/bas/index.cfm').rsplit('/', 1)[0]

@contextlib.contextmanager
def endpoint(body):
    folder = pathlib.Path(tempfile.mkdtemp(prefix='_ledger_check_', dir=ROOT))
    token = secrets.token_hex(32)
    try:
        (folder/'Application.cfc').write_text('''component {
            this.name="LedgerIsolatedChecks";
            this.mappings["/ledgerapp"]="''' + str(ROOT) + '''";
            function onRequestStart(target) {
                cfsetting(showdebugoutput=false);
                if (!listFind("127.0.0.1,::1,0:0:0:0:0:0:0:1",cgi.remote_addr) || !structKeyExists(url,"token") || compare(url.token,"''' + token + '''")!=0) { cfheader(statuscode=404); abort; }
            }
        }''')
        (folder/'run.cfm').write_text('<cfscript>cfcontent(type="application/json",reset=true);'+body+'</cfscript>')
        yield f'{BASE}/{folder.name}/run.cfm?token={token}'
    finally:
        shutil.rmtree(folder)

def execute(body):
    with endpoint(body) as url:
        try:
            with urllib.request.urlopen(url,timeout=60) as response:
                return json.loads(response.read().decode(),object_hook=lambda obj: {k.lower():v for k,v in obj.items()})
        except urllib.error.HTTPError as error:
            with error:
                raise AssertionError(error.read().decode()[:2000]) from None
