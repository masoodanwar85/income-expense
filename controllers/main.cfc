component {
    function init(fw) { variables.fw=fw; return this; }
    function default(rc) { rc.title="Overview";prepare(rc); }
    function reports(rc) { rc.title="Reports";prepare(rc); }
    private void function prepare(rc) {
        rc.period=application.periods.resolve(url);
        rc.month=rc.period.month;
        rc.monthLabel=rc.period.label;
        rc.records=application.ledger.records(owner=rc.user.id,startDate=rc.period.startDate,endDate=rc.period.endDate);
        rc.totals=application.ledger.totals(rc.records);
        rc.categories=[];
        for(var category in application.ledger.categories(rc.user.id)) {
            var amount=0;
            for(var item in rc.records) if(item.type=="expense" && item.category==category) amount+=item.amountCents;
            if(amount>0) arrayAppend(rc.categories,{name=category,amount=amount});
        }
        arraySort(rc.categories,function(a,b){return b.amount-a.amount;});
        rc.trend=[];
        // The chart covers exactly the selected period, including zero-activity months.
        var count=dateDiff("m",rc.period.startDate,rc.period.endDate);
        if(rc.period.mode=="monthly") {
            var days=daysInMonth(rc.period.startDate);
            for(var week=0;week<5;week++) {
                var start=week*7+1;
                if(start>days) break;
                var stop=min(start+6,days);
                var bucket=[];
                for(var item in rc.records) if(day(parseDateTime(item.date))>=start && day(parseDateTime(item.date))<=stop) arrayAppend(bucket,item);
                var totals=application.ledger.totals(bucket);
                arrayAppend(rc.trend,{label=start & "–" & stop,income=totals.income,expenses=totals.expenses});
            }
        } else {
            for(var n=0;n<count;n++) {
                var point=dateAdd("m",n,rc.period.startDate);
                var bucket=[];
                for(var item in rc.records) if(left(item.date,7)==dateFormat(point,"yyyy-mm")) arrayAppend(bucket,item);
                var totals=application.ledger.totals(bucket);
                arrayAppend(rc.trend,{label=dateFormat(point,"mmm"),income=totals.income,expenses=totals.expenses});
            }
        }
        rc.trendMax=1;
        for(var point in rc.trend) rc.trendMax=max(rc.trendMax,max(point.income,point.expenses));
    }
    function export(rc) {
        prepare(rc);
        var lines=['"Metric","Value"'];
        var metrics=[
            ["Period",rc.period.label],["Start date",dateFormat(rc.period.startDate,"yyyy-mm-dd")],
            ["End date",dateFormat(dateAdd("d",-1,rc.period.endDate),"yyyy-mm-dd")],
            ["Date basis","Recorded transaction dates"],
            ["Income excluding GST",numberFormat(rc.totals.income/100,"0.00")],
            ["Expenses excluding GST",numberFormat(rc.totals.expenses/100,"0.00")],
            ["Net business amount excluding GST",numberFormat(rc.totals.balance/100,"0.00")],
            ["GST collected",numberFormat(rc.totals.gst/100,"0.00")],
            ["GST paid",numberFormat(rc.totals.gstPaid/100,"0.00")],
            ["Claimable GST credits (entered)",numberFormat(rc.totals.claimableGst/100,"0.00")],
            ["Net GST collected less credits",numberFormat(rc.totals.netGst/100,"0.00")],
            ["Expense entries requiring GST review",rc.totals.pendingGst],
            ["Review status",rc.totals.pendingGst?"Provisional - expense GST review required":"Ready for accountant review"]
        ];
        for(var row in metrics) arrayAppend(lines,'"' & replace(toString(row[1]),'"','""',"all") & '","' & replace(toString(row[2]),'"','""',"all") & '"');
        cfheader(name="Content-Disposition",value='attachment; filename="ledger-bas-summary.csv"');
        variables.fw.renderData("text",arrayToList(lines,chr(13)&chr(10))).type(function(payload){return {contentType="text/csv; charset=utf-8",output=payload.data};});
    }
}
