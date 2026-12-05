@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Dispatch Sales Item'
@Metadata.allowExtensions: true
define view entity ZC_DIS_SALE_ITM
  as projection on ZI_DIS_SALE_ITM
{
  key ID1,
  key SalesOrder,
  key SalesOrderItem,  
      ID,
      

      Product,
      Color,
      ZSize,
      Plant,

      OrderQty,
      AvailableQty,
      PendingQty,
      DISQty,

      Customer,
      CustomerName,
      SalesOrg,
      
      zwbqty,
      zwobqty,
      zqty,

      _Header : redirected to parent ZC_DISPATCH_SALES
}
