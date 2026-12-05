@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Storage location Consumption'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZC_STORAGE_LOC 
provider contract transactional_query
  as projection on ZI_STORAGE_LOC
{
   key Product,
       StorageLocation
}
