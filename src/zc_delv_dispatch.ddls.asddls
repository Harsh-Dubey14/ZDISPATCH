@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Delivery Dispatch'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define root view entity zc_delv_dispatch 
as projection on zi_delv_dispatch
{key Uuid,
   key Salesorder,
   key Salesorderitem,
   key Material,
   key Sstring,
   Selqty,
   Qty,
   Box,
   Doc,
   Delv,
   mess,
   pack_no,
   pack_mess,
   action,
   sloc 
   
}
