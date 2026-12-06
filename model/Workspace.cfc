component {
    public any function init(string datasource="basDSN"){variables.datasource=arguments.datasource;return this;}
    public struct function preferences(required string owner){
        var q=queryExecute("SELECT gig_enabled,primary_enabled,super_enabled,default_module FROM bas_workspace_preferences WHERE user_id=:owner",{owner={value=arguments.owner,cfsqltype="cf_sql_varchar"}},{datasource=variables.datasource});
        if(!q.recordCount)return {gigEnabled=true,primaryEnabled=true,superEnabled=true,defaultModule="gig"};
        return {gigEnabled=q.gig_enabled[1]==1,primaryEnabled=q.primary_enabled[1]==1,superEnabled=q.super_enabled[1]==1,defaultModule=q.default_module[1]};
    }
    public void function save(required string owner,required struct fields){
        var f=arguments.fields;
        var p={};
        for(var key in ["gigEnabled","primaryEnabled","superEnabled"]){p[key]=structKeyExists(f,key) && isSimpleValue(f[key]) && toString(f[key])=="1";}
        if(!p.gigEnabled && !p.primaryEnabled && !p.superEnabled)throw(type="Tracker.Validation",message="Keep at least one workspace module visible.");
        var selected=structKeyExists(f,"defaultModule") && isSimpleValue(f.defaultModule)?f.defaultModule:"";
        if(!listFind("gig,primary,super",selected))throw(type="Tracker.Validation",message="Choose a valid default module.");
        var enabled={gig=p.gigEnabled,primary=p.primaryEnabled,super=p.superEnabled};
        if(!enabled[selected])throw(type="Tracker.Validation",message="Your default module must be visible.");
        queryExecute("INSERT INTO bas_workspace_preferences(user_id,gig_enabled,primary_enabled,super_enabled,default_module) VALUES(:owner,:gig,:primary,:super,:module) ON DUPLICATE KEY UPDATE gig_enabled=:gig,primary_enabled=:primary,super_enabled=:super,default_module=:module",{owner={value=arguments.owner,cfsqltype="cf_sql_varchar"},gig={value=p.gigEnabled?1:0,cfsqltype="cf_sql_integer"},primary={value=p.primaryEnabled?1:0,cfsqltype="cf_sql_integer"},super={value=p.superEnabled?1:0,cfsqltype="cf_sql_integer"},module={value=selected,cfsqltype="cf_sql_varchar"}},{datasource=variables.datasource});
    }
}
