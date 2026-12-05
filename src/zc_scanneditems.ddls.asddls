@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Scanned Items - Consumption View'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZC_ScannedItems
  provider contract transactional_query
  as projection on ZI_ScannedItems
{
      @UI.facet: [
        {
          id:            'ScannedItemHeader',
          purpose:       #STANDARD,
          type:          #IDENTIFICATION_REFERENCE,
          label:         'General Information',
          position:      10
        }
      ]
      @UI.lineItem: [ { position: 10, label: 'Scan ID' } ]
      @UI.identification: [ { position: 10 } ]
  key ScanID,
      @UI.lineItem: [ { position: 20, label: 'Sales Order' } ]
      @UI.identification: [ { position: 20 } ]
      @UI.selectionField: [ { position: 10 } ]
      @Search.defaultSearchElement: true
  key SalesOrder,
      @UI.lineItem: [ { position: 30, label: 'Sales Order Item' } ]
      @UI.identification: [ { position: 30 } ]
  key SalesOrderItem,
      @UI.lineItem: [ { position: 40, label: 'Product' } ]
      @UI.identification: [ { position: 40 } ]
      @UI.selectionField: [ { position: 20 } ]
      @Search.defaultSearchElement: true
  key Product,

      ScanID1,
      @UI.lineItem: [ { position: 50, label: 'Color' } ]
      @UI.identification: [ { position: 50 } ]
      color,

      @UI.lineItem: [ { position: 60, label: 'Size' } ]
      @UI.identification: [ { position: 60 } ]
      zsize,

      @UI.lineItem: [ { position: 70, label: 'Batch' } ]
      @UI.identification: [ { position: 70 } ]
      @UI.selectionField: [ { position: 30 } ]
      batch,


      @UI.lineItem: [ { position: 80, label: 'Plant' } ]
      @UI.identification: [ { position: 80 } ]
      Plant,

      @UI.lineItem: [ { position: 90, label: 'Storage Location' } ]
      @UI.identification: [ { position: 90 } ]
      StorageLocation,

      @UI.lineItem: [ { position: 90, label: 'Quantity' } ]
      @UI.identification: [ { position: 90 } ]
      Quantity,

      @UI.lineItem: [ { position: 100, label: 'Delivery' } ]
      @UI.identification: [ { position: 100 } ]
      delivery,

      @UI.lineItem: [ { position: 110, label: 'Delivery Item' } ]
      @UI.identification: [ { position: 110 } ]
      DeliveryItem
      //      _Header
}
