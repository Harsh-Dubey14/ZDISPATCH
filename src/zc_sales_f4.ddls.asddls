@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'sales order f4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity zc_sales_f4 
provider contract transactional_query
  as projection on zi_sales_f4
{
    key SalesOrder
}
