@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'delivery F4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZC_DELIVERY as select from zi_delivery
{
    
    key DeliveryDocument,
    ShipToParty
    
}
