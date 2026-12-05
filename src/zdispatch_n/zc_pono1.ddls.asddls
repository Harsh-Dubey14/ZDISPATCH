@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'po no F4'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZC_PONO1 
as select from ZI_PONO1
{
    key PurchaseOrder,
    key PurchaseOrderItem,
    Material,
    CompanyCode,
    Plant,
    Customer
}
