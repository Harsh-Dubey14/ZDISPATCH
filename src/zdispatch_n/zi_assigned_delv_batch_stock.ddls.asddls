@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Assigned delivery batch stock'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_Assigned_Delv_Batch_Stock
  as select from    I_DeliveryDocumentItem as Item
    left outer join ZI_BOX_CURRENT_PLANT   as Stock on  Stock.Batch               = Item.Batch
                                                    and Stock.CurrentPlant        = Item.Plant
                                                    and Stock.StorageLocation     = Item.StorageLocation
                                                    and Stock.BaseUnit            = Item.BaseUnit
                                                    and (
                                                       Stock.SDDocument           = ''
                                                       or(
                                                         Stock.SDDocument         = Item.ReferenceSDDocument
                                                         and Stock.SDDocumentItem = Item.ReferenceSDDocumentItem
                                                       )
                                                     )
{
  key Item.DeliveryDocument     as Delivery,
  key Item.DeliveryDocumentItem as AssignedItem,
      @Semantics.quantity.unitOfMeasure: 'StockUnit'
      cast( sum( coalesce( get_numeric_value( Stock.StockQuantity ), abap.decfloat34'0' ) )
        as abap.dec(23,3) )     as SystemStock,
      Item.BaseUnit             as StockUnit
}
where
  Item.Batch <> ''
group by
  Item.DeliveryDocument,
  Item.DeliveryDocumentItem,
  Item.BaseUnit
