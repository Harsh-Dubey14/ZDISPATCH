@EndUserText.label: 'Customer Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_OPEN_SO_CUSTOMER_F4
  as select distinct from I_SalesDocument as so

    left outer join       I_Customer      as cu on cu.Customer = so.SoldToParty

{
  key so.SalesDocument as SalesOrder,
      @EndUserText.label: 'Customer'
  key so.SoldToParty   as Customer,

      @EndUserText.label: 'Customer Name'
      cu.CustomerName  as CustomerName
}
where
  so.SalesOrganization <> '1000'
