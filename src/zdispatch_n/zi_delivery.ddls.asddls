@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'delivery F4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity zi_delivery as select from I_DeliveryDocument
{
   
   key DeliveryDocument ,
       ShipToParty 
   
}
