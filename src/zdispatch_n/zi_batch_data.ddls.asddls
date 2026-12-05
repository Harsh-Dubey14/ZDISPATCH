@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'for dispatch batch'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_batch_data
  as select from    zi_bags_dispatch  as a
    left outer join ZI_BOX_CURRENT_PLANT as b on  a.batch                        = b.Batch
                                        

{
  key a.batch,
  key a.zsize,
  key a.color,
      @Semantics.quantity.unitOfMeasure: 'BaseUnit'

      b.StockQuantity as quantity,
      b.BaseUnit,
      a.Style,
      b.CurrentPlant as plant,
      b.StorageLocation,
      b.SDDocument     as salesorder,
      b.SDDocumentItem as salesOrderItem
}
