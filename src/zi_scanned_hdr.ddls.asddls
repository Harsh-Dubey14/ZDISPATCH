@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Scanned Header Interface'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_SCANNED_HDR
  as select from zscanned_hdr

  composition [0..*] of ZI_ScannedItems as _Items
{
  key scanid1          as ScanID1,
      sales_order      as SalesOrder,
      sales_order_item as SalesOrderItem,
      product          as Product,
      status           as Status,
      delivery,
      msg              as Msg,
      zpgi,
      msg1,
      @Semantics.user.createdBy: true
      created_by       as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at       as CreatedAt,
      @Semantics.user.lastChangedBy: true
      last_changed_by  as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at  as LastChangedAt,
      _Items
}
