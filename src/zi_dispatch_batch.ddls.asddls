@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Distach Batch'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_dispatch_batch
  as select from zdispatch_batch
{
  key salesorder     as Salesorder,
  key salesorderitem as Salesorderitem,
  key material       as Material,
  key sstring        as Sstring,
      selqty         as Selqty,
      qty            as Qty,
      box            as Box,
      doc            as Doc
}
