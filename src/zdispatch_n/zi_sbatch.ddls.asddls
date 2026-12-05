@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'scan batch data'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_sbatch
  as select from    zscanned_hdr   as a
    left outer join zscanned_items as b on b.scanid1 = a.scanid1
{
  key a.sales_order,
  key a.sales_order_item,
      a.delivery,
      b.product          as Product,
      b.color            as Color,
      b.zsize            as Zsize,
      b.batch            as Batch,
      b.plant            as Plant,
      b.storage_location as StorageLocation,
      b.quantity         as Quantity
}
