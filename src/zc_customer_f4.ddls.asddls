@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'customer f4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity zc_customer_f4 
provider contract transactional_query
  as projection on zi_customer_fr
{
    key BusinessPartner,
    BusinessPartnerName
}
