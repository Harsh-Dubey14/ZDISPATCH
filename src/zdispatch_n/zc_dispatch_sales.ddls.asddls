@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Dispatch Sales'
@Metadata.allowExtensions: true
define root view entity ZC_DISPATCH_SALES 
provider contract transactional_query
  as projection on ZI_DISPATCH_SALES
{
  key ID,
  key SalesOrder,
  key SalesOrderItem,

      Product,
      Delivery,
      DeliveryItem,
      Msg,
      action,  
      @Semantics.user.createdBy: true
      CreatedBy,
      CreatedAt,
      @Semantics.user.lastChangedBy: true
      LastChangedBy,
      LastChangedAt,

      _Item : redirected to composition child ZC_DIS_SALE_ITM
}

