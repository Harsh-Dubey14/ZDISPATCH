@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Storage location'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_STORAGE_LOC 
as select from I_StockQuantityCurrentValue_2(
    P_DisplayCurrency : 'INR' )
{
        key Product,
            StorageLocation
}
group by Product,
         StorageLocation   
