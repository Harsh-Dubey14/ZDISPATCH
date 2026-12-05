@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Scanned Items - Interface View'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_ScannedItems
  as select from zscanned_items

  association to parent ZI_SCANNED_HDR as _Header on $projection.ScanID1 = _Header.ScanID1
  //                                                  and $projection.SalesOrder     = _Header.SalesOrder
  //                                                  and $projection.SalesOrderItem = _Header.SalesOrderItem
  //                                                  and $projection.Product        = _Header.Product

{
  key scanid           as ScanID,
  key sales_order      as SalesOrder,
  key sales_order_item as SalesOrderItem,
  key product          as Product,
      scanid1          as ScanID1,
      color,
      zsize,
      batch,
      //      box_id           as BoxID,
      //      sort_string      as SortString,
      plant            as Plant,
      storage_location as StorageLocation,
      quantity         as Quantity,
      delivery,
      deliveryitem     as DeliveryItem,
      uom              as Uom,
      _Header
}
