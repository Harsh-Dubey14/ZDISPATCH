@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'customer f4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity zi_customer_fr
  as select distinct from I_SalesOrder      as a

    left outer join       I_BusinessPartner as b on a.SoldToParty = b.BusinessPartner
{
  key a.SoldToParty as BusinessPartner,
      b.BusinessPartnerName
}
where
  a.SalesOrganization <> '1000'
group by
  a.SoldToParty,
  b.BusinessPartnerName
