component {
    private string function field(required struct source,required string key,string fallback="") {
        return structKeyExists(arguments.source,arguments.key) && isSimpleValue(arguments.source[arguments.key]) ? toString(arguments.source[arguments.key]) : arguments.fallback;
    }
    public struct function resolve(struct selection={},date today=now()) {
        var currentFy=year(arguments.today)-(month(arguments.today)<7?1:0);
        var currentQuarter=fix(((month(arguments.today)+5) mod 12)/3)+1;
        var mode=field(arguments.selection,"period","monthly");
        if(!listFind("monthly,quarterly,annual",mode)) mode="monthly";
        var selectedMonth=field(arguments.selection,"month",dateFormat(arguments.today,"yyyy-mm"));
        if(!reFind("^[0-9]{4}-(0[1-9]|1[0-2])$",selectedMonth) || val(left(selectedMonth,4))<1900 || val(left(selectedMonth,4))>2100) selectedMonth=dateFormat(arguments.today,"yyyy-mm");
        var selectedFy=field(arguments.selection,"fy",toString(currentFy));
        if(!reFind("^[0-9]{4}$",selectedFy) || val(selectedFy)<1900 || val(selectedFy)>2099) selectedFy=toString(currentFy);
        var quarter=field(arguments.selection,"quarter",toString(currentQuarter));
        if(!reFind("^[1-4]$",quarter)) quarter=toString(currentQuarter);
        var result={mode=mode,month=selectedMonth,fy=val(selectedFy),quarter=val(quarter)};
        if(mode=="monthly") {
            result.startDate=createDate(val(left(selectedMonth,4)),val(right(selectedMonth,2)),1);
            result.endDate=dateAdd("m",1,result.startDate);
            result.label=dateFormat(result.startDate,"mmmm yyyy");
        } else {
            result.startDate=createDate(result.fy,7,1);
            if(mode=="quarterly") result.startDate=dateAdd("m",(result.quarter-1)*3,result.startDate);
            result.endDate=dateAdd("m",mode=="annual"?12:3,result.startDate);
            result.label=(mode=="annual"?"Financial year ":"Q" & result.quarter & " · FY ") & result.fy & "–" & right(toString(result.fy+1),2);
        }
        result.rangeLabel=dateFormat(result.startDate,"dd mmm yyyy") & " – " & dateFormat(dateAdd("d",-1,result.endDate),"dd mmm yyyy");
        result.query="period=" & mode & "&month=" & selectedMonth & "&fy=" & result.fy & "&quarter=" & result.quarter;
        return result;
    }
}
