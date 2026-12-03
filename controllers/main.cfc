component {
    function init(fw) { variables.fw=fw; return this; }
    function default(rc) {
        rc.title="Overview";
        prepare(rc);
    }
    function reports(rc) {
        rc.title="Reports";
        prepare(rc);
    }
    private void function prepare(rc) {
        rc.month=structKeyExists(url,"month") && isSimpleValue(url.month) && reFind("^\d{4}-(0[1-9]|1[0-2])$",url.month) && left(url.month,4)>=1900 && left(url.month,4)<=2100 ? url.month : dateFormat(now(),"yyyy-mm");
        rc.monthLabel=dateFormat(parseDateTime(rc.month & "-01"),"mmmm yyyy");
        rc.records=application.ledger.records(rc.user.id,rc.month);
        rc.totals=application.ledger.totals(rc.records);
        rc.categories=[];
        for (var category in application.ledger.categories()) {
            var amount=0;
            for (var item in rc.records) if (item.type=="expense" && item.category==category) amount+=item.amountCents;
            if (amount>0) arrayAppend(rc.categories,{name=category,amount=amount});
        }
        arraySort(rc.categories,function(a,b) { return b.amount-a.amount; });
        rc.trend=[];
        var end=parseDateTime(rc.month & "-01");
        for (var i=5;i>=0;i--) {
            var point=dateAdd("m",-i,end);
            // Entries cannot predate 1900; earlier trend buckets are empty.
            var totals=application.ledger.totals(year(point)<1900 ? [] : application.ledger.records(rc.user.id,dateFormat(point,"yyyy-mm")));
            arrayAppend(rc.trend,{label=dateFormat(point,"mmm"),income=totals.income,expenses=totals.expenses});
        }
        rc.trendMax=1;
        for (var point in rc.trend) rc.trendMax=max(rc.trendMax,max(point.income,point.expenses));
    }
}
