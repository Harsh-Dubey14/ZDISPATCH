@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'scan header consumption view'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZC_SCANNED_HDR
  provider contract transactional_query
  as projection on ZI_SCANNED_HDR
{

  key ScanID1,
      SalesOrder,
      SalesOrderItem,
      Product,
      Status,
      Msg,
      @Semantics.user.createdBy: true
      CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      CreatedAt,
      @Semantics.user.lastChangedBy: true
      LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      LastChangedAt,
      /* Associations */
      _Items
}
