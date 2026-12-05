@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'scan batch data'
@Metadata.ignorePropagatedAnnotations: true
define view entity zc_sbatch
  as select from zi_sbatch
{
  key sales_order,
  key sales_order_item,
      delivery,
      Product,
      Color,
      Zsize,
      Batch,
      Plant,
      StorageLocation,
      Quantity
}
