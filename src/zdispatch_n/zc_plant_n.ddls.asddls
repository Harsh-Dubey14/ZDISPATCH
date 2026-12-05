@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Plant F4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZC_PLANT_N as select from ZI_PLANT_N

{
   
   key Plant,
   PlantName 
   
}
