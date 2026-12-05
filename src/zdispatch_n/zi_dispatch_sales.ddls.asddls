@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Dispatch Sales'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_DISPATCH_SALES 
as select from zdispatch_sales
  composition [0..*] of ZI_DIS_SALE_ITM as _Item
{
  key id                as ID,
  key sales_order       as SalesOrder,
  key sales_order_item  as SalesOrderItem,
      delivery          as Delivery,
      delv_item         as DeliveryItem,
      product           as Product,
      
      msg               as Msg,
      action,  
      @Semantics.user.createdBy: true
      created_by        as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at        as CreatedAt,
      @Semantics.user.createdBy: true
      last_changed_by   as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at   as LastChangedAt,

      _Item
}
