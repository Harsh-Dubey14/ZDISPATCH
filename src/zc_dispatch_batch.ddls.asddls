@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'consumption view'
@Metadata.ignorePropagatedAnnotations: true
define root view entity Zc_dispatch_batch
  provider contract transactional_query
  as projection on ZI_dispatch_batch
{

  key Salesorder,
  key Salesorderitem,
  key Material,
  key Sstring,
      Selqty,
      Qty,
      Box,
      Doc
}
