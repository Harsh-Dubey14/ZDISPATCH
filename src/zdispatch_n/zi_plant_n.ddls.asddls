@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Plant F4'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_PLANT_N 
as select from I_Plant as Plant
{
     key Plant.Plant,
      Plant.PlantName
}
