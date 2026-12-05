@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'dispatch delivery api'
@Metadata.ignorePropagatedAnnotations: true
define root view entity zi_delv_dispatch 
as select from zdispatch_delv
{
    key uuid as Uuid, 
    key salesorder as Salesorder,
    key salesorderitem as Salesorderitem,
    key material as Material,
     key sstring,
     selqty,
       qty,
       box,
       doc,
       delv,
       mess,
       pack_no,
       pack_mess,
       action,
       sloc 
//    qty as Qty,
//    doc as Doc,
//    delv as Delv,
//    delv_mess as mess,
//    pack_no,
//    pack_mess,
//    action
    
}
