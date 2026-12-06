component {
 function init(fw){variables.fw=fw;return this;}
 function default(rc){rc.title="Shared fund directory";rc.funds=application.superannuation.funds();}
 function edit(rc){rc.title="Fund directory entry";rc.entry={id="",name="",address1="",address2="",suburb="",state="",postcode="",contact_person="",contact_email="",contact_phone=""};if(structKeyExists(url,"id")&&isSimpleValue(url.id)&&len(url.id))rc.entry=application.superannuation.getFund(url.id);}
 function save(rc){var values={};for(var key in ["id","name","address1","address2","suburb","state","postcode","contact_person","contact_email","contact_phone"])values[key]=structKeyExists(form,key)&&isSimpleValue(form[key])?form[key]:"";try{application.superannuation.saveFund(rc.user.id,values);session.notice="Fund saved.";variables.fw.redirect("funds.default");}catch(Tracker.Validation e){rc.entry=values;rc.title="Fund directory entry";rc.error=e.message;variables.fw.setView("funds.edit");}}
 function delete(rc){try{application.superannuation.removeFund(rc.user.id,structKeyExists(form,"id")&&isSimpleValue(form.id)?form.id:"");session.notice="Fund deleted.";variables.fw.redirect("funds.default");}catch(Tracker.Validation e){default(rc);rc.error=e.message;variables.fw.setView("funds.default");}}
}
