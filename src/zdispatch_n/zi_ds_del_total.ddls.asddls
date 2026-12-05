@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Total Delivered Quantity'
define view entity ZI_DS_DEL_TOTAL
  as select from ZI_DS_DEL as Del
{
  key Del.SalesOrder,
  key Del.SalesOrderItem,
      cast( sum( Del.DeliveryQuantity )           as abap.dec(23,3) ) as TotalDeliveredQuantity,
      cast( sum( Del.DeliveryQuantityInBaseUnit ) as abap.dec(23,3) ) as TotalDeliveredQtyInBaseUnit
}
group by
  Del.SalesOrder,
  Del.SalesOrderItem
