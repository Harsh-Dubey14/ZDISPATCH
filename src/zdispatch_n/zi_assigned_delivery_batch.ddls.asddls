@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Assigned delivery batches'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_Assigned_Delivery_Batch
  as select from    I_DeliveryDocumentItem       as Item
    left outer join zi_bags_dispatch             as BatchDetails on  BatchDetails.batch = Item.Batch
                                                                 and BatchDetails.Style = Item.Material
    inner join      ZI_Assigned_Delv_Batch_Stock as Stock        on  Stock.Delivery     = Item.DeliveryDocument
                                                                 and Stock.AssignedItem = Item.DeliveryDocumentItem
{
  key Item.DeliveryDocument                       as Delivery,
  key Item.DeliveryDocumentItem                   as AssignedItem,
  key coalesce( BatchDetails.color, '' )          as Color,
  key coalesce( BatchDetails.zsize, '' )          as ZSize,
      case when Item.HigherLvlItmOfBatSpltItm = '000000'
           then Item.DeliveryDocumentItem
           else Item.HigherLvlItmOfBatSpltItm end as DeliveryItem,
      Item.Batch                                  as Batch,
      Item.Material                               as Product,
      @Semantics.quantity.unitOfMeasure: 'AssignedUnit'
      Item.ActualDeliveryQuantity                 as AssignedQuantity,
      Item.DeliveryQuantityUnit                   as AssignedUnit,
      @Semantics.quantity.unitOfMeasure: 'StockUnit'
      Stock.SystemStock                           as SystemStock,
      Stock.StockUnit                             as StockUnit
}
where
  Item.Batch <> ''
group by
  Item.DeliveryDocument,
  Item.DeliveryDocumentItem,
  Item.HigherLvlItmOfBatSpltItm,
  Item.Batch,
  Item.Material,
  Item.ActualDeliveryQuantity,
  Item.DeliveryQuantityUnit,
  Stock.SystemStock,
  Stock.StockUnit,
  BatchDetails.color,
  BatchDetails.zsize
