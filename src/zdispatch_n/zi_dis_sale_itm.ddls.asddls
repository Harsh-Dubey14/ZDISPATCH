@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'item'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_DIS_SALE_ITM 
as select from zdis_sale_itm
  association to parent ZI_DISPATCH_SALES as _Header
    on $projection.ID = _Header.ID
    and $projection.SalesOrder    = _Header.SalesOrder
    and $projection.SalesOrderItem = _Header.SalesOrderItem
{
  key id1               as ID1,
  key sales_order           as SalesOrder,
  key sales_order_item      as SalesOrderItem,
  id                    as ID,

  

  product               as Product,
  color                 as Color,
  zsize                 as ZSize,
  plant                 as Plant,

  order_qty             as OrderQty,
  available_qty         as AvailableQty,
  pending_qty           as PendingQty,
  dis_qty               as DISQty,

  customer              as Customer,
  customer_name         as CustomerName,
  sales_org             as SalesOrg,
  zwbqty,
  zwobqty,
  zqty,
  

  _Header
}
