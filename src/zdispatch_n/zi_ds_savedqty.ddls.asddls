@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Dispatch Saved Item Quantity'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_DS_SAVEDQTY
  as select from zdis_sale_itm as i
{
  key i.id               as DispatchID,
  key i.sales_order      as SalesOrder,
  key i.sales_order_item as SalesOrderItem,

      max( i.zqty ) as ZQty
}
group by
  i.id,
  i.sales_order,
  i.sales_order_item
