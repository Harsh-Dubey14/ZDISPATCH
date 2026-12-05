@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'sales f4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity zi_sales_f4
as select distinct from  I_SalesOrder
{
    
    key SalesOrder
}
